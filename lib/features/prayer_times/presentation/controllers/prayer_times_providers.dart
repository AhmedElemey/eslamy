import 'dart:async';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../models/prayer_times.dart';
import '../../service/location_service.dart';
import '../../service/prayer_calculator.dart';
import '../../service/prayer_times_service.dart';
import '../../../settings/service/settings_database.dart';
import '../../../settings/presentation/controllers/hijri_adjustment_provider.dart';
import '../../../settings/presentation/controllers/language_providers.dart';
import '../../../../core/notifications/adhan_downloads.dart';
import '../../../../core/notifications/notification_service.dart';

final locationServiceProvider = Provider((ref) => LocationService());

enum LocationEnableResult { activated, openedSettings, denied, failed }

class PrayerTimesState {
  final DailyPrayerTimes? timings;

  /// Works out any other day's times for the same place as [timings].
  final PrayerTimesConfig? config;
  final double? qiblaDirection;
  final bool isLoading;
  final String? error;
  final bool usingFallbackLocation;

  const PrayerTimesState({
    this.timings,
    this.config,
    this.qiblaDirection,
    this.isLoading = false,
    this.error,
    this.usingFallbackLocation = false,
  });

  PrayerTimesState copyWith({
    DailyPrayerTimes? timings,
    PrayerTimesConfig? config,
    double? qiblaDirection,
    bool? isLoading,
    String? error,
    bool? usingFallbackLocation,
  }) {
    return PrayerTimesState(
      timings: timings ?? this.timings,
      config: config ?? this.config,
      qiblaDirection: qiblaDirection ?? this.qiblaDirection,
      isLoading: isLoading ?? this.isLoading,
      error: error,
      usingFallbackLocation:
          usingFallbackLocation ?? this.usingFallbackLocation,
    );
  }
}

/// Kept alive for the app lifetime (not autoDispose): both the home card and
/// the dedicated prayer times / qibla pages read from this one provider, and
/// its data only changes once a day.
class PrayerTimesNotifier extends StateNotifier<PrayerTimesState>
    with WidgetsBindingObserver {
  PrayerTimesNotifier(this._service, this._locationService)
    : super(const PrayerTimesState()) {
    WidgetsBinding.instance.addObserver(this);
    // 20s is well inside a prayer's clock minute, so a boundary is not
    // skipped just because the tick landed a few seconds after HH:MM:00.
    _adhanTick = Timer.periodic(const Duration(seconds: 20), (_) {
      unawaited(_onAdhanTick());
    });
    load();
  }

  final PrayerTimesService _service;
  final LocationService _locationService;
  Timer? _adhanTick;
  int _loadSerial = 0;
  int _scheduleSerial = 0;

  /// Set when Enable opens system Settings. The next resume reloads times
  /// with whatever permission the user just changed.
  bool _awaitingSettingsReturn = false;
  bool _enableInFlight = false;

  final _permissionsAsked = Completer<void>();

  /// Completes once the user has answered the system's location and
  /// notification prompts, now or in the past.
  Future<void> get permissionsAsked => _permissionsAsked.future;

  @override
  void dispose() {
    _adhanTick?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState lifecycle) {
    if (lifecycle == AppLifecycleState.resumed) {
      if (_awaitingSettingsReturn) {
        _awaitingSettingsReturn = false;
        unawaited(load(requestFreshLocation: true));
      }
      unawaited(_onAdhanTick());
    }
  }

  /// Enable button on the Cairo fallback banner. A plain reload does nothing
  /// once Android has stopped showing the permission dialog, or when Location
  /// Services are off — those cases have to open system Settings, then reload
  /// when the user comes back.
  Future<LocationEnableResult> enableLocation() async {
    if (_enableInFlight) return LocationEnableResult.denied;
    _enableInFlight = true;
    state = state.copyWith(isLoading: true, error: null);
    try {
      final access = await _locationService.requestAccess();
      if (!mounted) return LocationEnableResult.failed;
      switch (access) {
        case LocationAccess.needsLocationSettings:
          return await _openSettings(_locationService.openLocationSettings);
        case LocationAccess.needsAppSettings:
          return await _openSettings(_locationService.openAppSettings);
        case LocationAccess.denied:
          state = state.copyWith(isLoading: false);
          return LocationEnableResult.denied;
        case LocationAccess.granted:
          break;
      }

      await load(requestFreshLocation: true);
      if (!mounted) return LocationEnableResult.failed;
      return state.usingFallbackLocation
          ? LocationEnableResult.failed
          : LocationEnableResult.activated;
    } catch (e, st) {
      _awaitingSettingsReturn = false;
      debugPrint('Enable location failed: $e\n$st');
      if (mounted) state = state.copyWith(isLoading: false);
      return LocationEnableResult.failed;
    } finally {
      _enableInFlight = false;
    }
  }

  Future<LocationEnableResult> _openSettings(
    Future<bool> Function() open,
  ) async {
    _awaitingSettingsReturn = true;
    state = state.copyWith(isLoading: false);
    final opened = await open();
    if (!opened) {
      _awaitingSettingsReturn = false;
      return LocationEnableResult.failed;
    }
    return LocationEnableResult.openedSettings;
  }

  Future<void> load({bool requestFreshLocation = false}) async {
    final serial = ++_loadSerial;
    state = state.copyWith(isLoading: true, error: null);
    try {
      var location = await _locationService.getCachedPosition();
      if (requestFreshLocation || state.timings == null) {
        // A location fix can take many seconds, so show the times of the last
        // known place meanwhile.
        if (state.timings == null && location != null) {
          await _show(location, serial, isLoading: true);
        }
        final position = await _locationService.getCurrentPosition();
        if (position != null) {
          location = (position.latitude, position.longitude);
        }
      }

      final config = await _show(
        location ?? (fallbackLatitude, fallbackLongitude),
        serial,
        isLoading: false,
        fallback: location == null,
      );
      if (config != null) unawaited(_scheduleAdhan(config));
    } catch (e) {
      if (!mounted || serial != _loadSerial) return;
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  /// Puts today's times at [location] in [state], unless a newer [load] has
  /// started. Returns null in that case.
  Future<PrayerTimesConfig?> _show(
    (double, double) location,
    int serial, {
    required bool isLoading,
    bool fallback = false,
  }) async {
    final (lat, lng) = location;
    final config = await _service.configFor(lat, lng);
    if (!mounted || serial != _loadSerial) return null;
    state = state.copyWith(
      timings: config.timesFor(DateTime.now()),
      config: config,
      qiblaDirection: PrayerCalculator.qiblaDirection(lat, lng),
      isLoading: isLoading,
      usingFallbackLocation: fallback,
    );
    return config;
  }

  /// Reworks the shown times with the saved Hijri adjustment. Not a [load],
  /// which would discard a location fix that is still being waited for.
  Future<void> applyHijriAdjustmentChange() async {
    final current = state.config;
    if (current == null) return; // The first load reads the setting itself.
    final config = await _show(
      (current.latitude, current.longitude),
      _loadSerial,
      isLoading: state.isLoading,
      fallback: state.usingFallbackLocation,
    );
    // In some countries Isha is later during Ramadan.
    if (config != null && !state.isLoading) await _scheduleAdhan(config);
  }

  /// Applies an Adhan Alerts on/off change immediately — called when the
  /// user flips the toggle in Settings, so alerts start or stop firing
  /// right away instead of waiting for the next cold-start prayer-times
  /// load. Schedules using already-known timings/location when available;
  /// if timings haven't loaded yet, the next [load] call will schedule
  /// them (it already checks the saved enabled flag).
  Future<void> applyAdhanEnabledChange(bool enabled) async {
    if (!enabled) {
      _scheduleSerial++; // Drop any scheduling still in progress.
      await NotificationService().cancelAdhan();
      return;
    }
    await applyAlertPreferencesChange();
  }

  /// Reschedules with the saved [PrayerAlertPreferences], called when the
  /// user changes a prayer's alert or the reminder in the settings.
  Future<void> applyAlertPreferencesChange() async {
    final config = state.config;
    if (config == null) {
      await load();
      return;
    }
    await _scheduleAdhan(config);
  }

  /// Fires an Adhan if a prayer's HH:MM is the current clock minute, and
  /// reloads/reschedules when the calendar day has rolled over (the
  /// provider is kept alive, so [load] would otherwise never run again).
  Future<void> _onAdhanTick() async {
    try {
      final timings = state.timings;
      if (timings == null) return;

      final now = DateTime.now();
      final loadedDay = DateTime(
        timings.date.year,
        timings.date.month,
        timings.date.day,
      );
      final today = DateTime(now.year, now.month, now.day);
      if (loadedDay != today) {
        await load();
        return;
      }

      if (!await SettingsDatabase().getAdhanEnabled()) return;
      await NotificationService().notifyIfPrayerTimeNow(
        date: today,
        times: timings.alertTimes,
        preferences: await SettingsDatabase().getPrayerAlertPreferences(),
        l10n: await loadStoredLocalizations(),
      );
    } catch (e, st) {
      debugPrint('Adhan tick failed: $e\n$st');
    }
  }

  /// Schedules the coming days' Adhan alerts once the location is known.
  /// Best-effort: failures here must never surface as a prayer-times error.
  Future<void> _scheduleAdhan(PrayerTimesConfig config) async {
    final serial = ++_scheduleSerial;
    try {
      final enabled = await SettingsDatabase().getAdhanEnabled();
      if (!enabled) return;
      // Adhan is enabled by default, so this may be the first time we ever
      // touch notification permissions for a given user — without this,
      // Android 13+ silently drops every scheduled alert because
      // POST_NOTIFICATIONS was never granted (iOS prompts happen earlier,
      // inside NotificationService.init()). Safe to call on every load:
      // once the OS has recorded a decision, requesting again is a no-op
      // that doesn't re-show any dialog.
      await NotificationService().requestPermissions();
      if (!_permissionsAsked.isCompleted) _permissionsAsked.complete();
      final preferences = await SettingsDatabase().getPrayerAlertPreferences();
      final l10n = await loadStoredLocalizations();
      // A newer change (or switching alerts off) has taken over meanwhile.
      if (serial != _scheduleSerial) return;
      await NotificationService().scheduleAdhan(
        days: config.alertDays(NotificationService.scheduledDays),
        preferences: preferences,
        l10n: l10n,
      );
      unawaited(AdhanDownloads.ensureFor(preferences));
    } catch (e, st) {
      // Adhan scheduling is a side effect — never block or fail the main
      // flow. Still surface it (Crashlytics is release-only, gated in
      // main.dart) — this used to be a bare silent catch, which made a
      // release-only scheduling failure completely undiagnosable.
      debugPrint('Adhan scheduling failed: $e\n$st');
      unawaited(
        FirebaseCrashlytics.instance.recordError(
          e,
          st,
          reason: 'Adhan scheduling failed',
          fatal: false,
        ),
      );
    }
  }
}

final prayerTimesProvider =
    StateNotifierProvider<PrayerTimesNotifier, PrayerTimesState>((ref) {
      final service = ref.watch(prayerTimesServiceProvider);
      final locationService = ref.watch(locationServiceProvider);
      final notifier = PrayerTimesNotifier(service, locationService);
      ref.listen(hijriAdjustmentProvider, (_, _) {
        unawaited(notifier.applyHijriAdjustmentChange());
      });
      return notifier;
    });
