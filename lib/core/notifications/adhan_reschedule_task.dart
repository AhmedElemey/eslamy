import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:workmanager_android/workmanager_android.dart';
import 'package:workmanager_platform_interface/workmanager_platform_interface.dart';

import '../../features/prayer_times/service/location_service.dart';
import '../../features/prayer_times/service/prayer_times_service.dart';
import '../../features/settings/service/settings_database.dart';
import '../../features/settings/presentation/controllers/language_providers.dart';
import '../localization/app_localizations.dart';
import '../widget/widget_data_service.dart';
import '../widget/widget_timeline.dart';
import 'notification_service.dart';

/// scheduleAdhan() covers a limited number of days, and is otherwise only
/// re-run when the app is opened (see PrayerTimesNotifier.load). This periodic
/// WorkManager task keeps adding the days that come into range, so alerts go on
/// for someone who never opens the app. Prayer times are worked out on the
/// device, so it needs no internet.
///
/// Uses workmanager_android directly rather than the workmanager meta
/// package: at the time of writing, workmanager_android's last 0.9.x release
/// needs a newer workmanager_platform_interface than workmanager_apple's
/// last 0.9.x release implements, and the next workmanager major version
/// requires a newer Flutter SDK than this project targets. Android is also
/// the only platform that needs this — iOS local notifications already
/// survive a reboot on their own — so depending on the Android platform
/// package alone sidesteps the conflict entirely instead of overriding
/// around it.
const adhanRescheduleTaskName = 'adhanRescheduleTask';
const _adhanRescheduleUniqueName = 'adhan-reschedule';

@pragma('vm:entry-point')
void adhanRescheduleCallbackDispatcher() {
  WidgetsFlutterBinding.ensureInitialized();
  WorkmanagerFlutterApi.setUp(_AdhanRescheduleFlutterApi());
}

class _AdhanRescheduleFlutterApi extends WorkmanagerFlutterApi {
  @override
  Future<bool> executeTask(
    String taskName,
    Map<String?, Object?>? inputData,
  ) async {
    if (taskName != adhanRescheduleTaskName) return true;
    try {
      final cached = await LocationService().getCachedPosition();
      // Without a location the app schedules alerts for the fallback city, so
      // keep those going too. With no alerts either, the app hasn't got that
      // far yet; let it do the first scheduling.
      if (cached == null && !await NotificationService().hasPrayerAlerts()) {
        return true;
      }
      final (lat, lng) = cached ?? (fallbackLatitude, fallbackLongitude);

      final config = await PrayerTimesService().configFor(lat, lng);
      final l10n = await loadStoredLocalizations();
      await _refreshHomeWidget(config, l10n);

      if (!await SettingsDatabase().getAdhanEnabled()) return true;
      await NotificationService().scheduleAdhan(
        days: config.alertDays(NotificationService.scheduledDays),
        preferences: await SettingsDatabase().getPrayerAlertPreferences(),
        l10n: l10n,
      );
    } catch (e, st) {
      // Best-effort background refresh — leave whatever was already
      // scheduled untouched on failure rather than surfacing an error
      // with no UI to show it in. Still log it: this isolate never calls
      // Firebase.initializeApp() (unlike the main isolate or
      // _firebaseMessagingBackgroundHandler above), so Crashlytics isn't
      // available here — debugPrint is still visible via `adb logcat` on a
      // release build, which a bare silent catch was not.
      debugPrint('Adhan reschedule task failed: $e\n$st');
    }
    return true;
  }

  /// Adds the days that came into range to the home-screen widget too. Its
  /// failure must not keep the alerts from being scheduled.
  Future<void> _refreshHomeWidget(
    PrayerTimesConfig config,
    AppLocalizations l10n,
  ) async {
    try {
      await WidgetDataService.pushTimeline(
        await WidgetTimeline.load(config: config, l10n: l10n),
      );
    } catch (e, st) {
      debugPrint('Home widget refresh failed: $e\n$st');
    }
  }

  @override
  Future<void> backgroundChannelInitialized() async {}
}

/// Registers the periodic reschedule task. Safe to call on every app start:
/// [ExistingPeriodicWorkPolicy.update] keeps the running schedule, and also
/// lifts the network requirement that earlier versions registered it with.
/// No-op on non-Android platforms.
Future<void> registerAdhanRescheduleTask() async {
  if (!Platform.isAndroid) return;
  final workmanager = WorkmanagerAndroid();
  await workmanager.initialize(adhanRescheduleCallbackDispatcher);
  await workmanager.registerPeriodicTask(
    _adhanRescheduleUniqueName,
    adhanRescheduleTaskName,
    frequency: const Duration(hours: 12),
    existingWorkPolicy: ExistingPeriodicWorkPolicy.update,
  );
}
