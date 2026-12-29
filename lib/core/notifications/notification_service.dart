import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import 'package:flutter/foundation.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import '../localization/app_localizations.dart';
import 'adhan_delivery.dart';
import 'adhan_sound.dart';
import 'prayer_alert_preferences.dart';

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;
  static const _dailyChannelId = 'daily_werd_v2';
  // Separate channels because Android ties the sound to the channel: these two
  // use the device's normal notification sound instead of the adhan.
  static const _prayerChannelId = 'prayer_time_v1';
  static const _reminderChannelId = 'prayer_reminder_v1';

  /// Channel of the push messages sent from Firebase. The manifest names it
  /// too, for the ones Firebase shows by itself while the app is closed. A new
  /// sound needs a new id in both places.
  static const messageChannelId = 'messages_v1';
  static const _messageSound = RawResourceAndroidNotificationSound(
    'message_sound',
  );
  String _dailyChannelName = 'Daily Wird';
  String _dailyChannelDescription = 'Daily reminder for your Wird';
  String _adhanChannelName = 'Adhan';
  String _adhanChannelDescription = 'Call-to-prayer alert at each prayer time';
  String _prayerChannelName = 'Prayer times';
  String _prayerChannelDescription =
      'Prayer time notification without the adhan sound';
  String _reminderChannelName = 'Prayer reminders';
  String _reminderChannelDescription = 'Reminder shortly before each prayer';
  String _messageChannelName = 'Messages';
  String _messageChannelDescription = 'Messages from the app';

  // Android can play the *full* adhan recording, like a dedicated athan app
  // (e.g. Nusuk) rather than a short notification blip. Each AdhanSound is a
  // recording, bundled in android/app/src/main/res/raw or downloaded once by
  // AdhanDownloads, with a channel of its own
  // (adhan_full.mp3 is a copy of assets/audio/adhan_alafasy.mp3, which only
  // iOS bundles, for the Settings preview button). The channels are also given AudioAttributesUsage.alarm
  // (see below) so it plays through the device's Alarm volume/DND exemption
  // instead of the Notification stream — otherwise a multi-minute sound on a
  // channel with normal notification audio attributes would be cut short the
  // moment the user's ringer is silenced.
  //
  // iOS has no equivalent: Apple silently ignores/truncates any notification
  // sound file over ~30 seconds, so a full multi-minute adhan cannot play via
  // UNNotificationSound at all — only a real foreground audio session (or a
  // Critical Alert, which carries the same length ceiling) can play audio
  // that long, and neither fires unattended at a scheduled background time
  // the way a plain local notification does. iOS keeps the existing 18s trim
  // (ios/Runner/adhan_call.caf) until/unless that bigger redesign happens, so
  // the choice of adhan has no effect there.
  //
  // Channel ids carry a version suffix because Android locks a channel's
  // sound *and* audio attributes at creation time; bump it again if either
  // ever changes, or existing installs keep the old channel's behavior.
  static const _adhanPrayerNames = PrayerAlertPreferences.prayerNames;
  static const _adhanBaseId = 3000;
  static const _reminderBaseId = 3100;

  /// How many days ahead alerts are scheduled. Long enough to outlast a phone
  /// that stops the app's background work for a while.
  static const scheduledDays = 10;

  // iOS keeps only the 64 nearest pending notifications per app. These limits
  // use at most 55, leaving room for the app's other reminders.
  static const _iosAdhanDays = 9;
  static const _iosReminderDays = 2;

  // Each day has its own block of ids, reused after this many days. Must be
  // more than the number of days that can be scheduled at once.
  static const _idDayBlocks = 16;
  // Prevents the foreground minute-tick from re-firing an Adhan that was
  // already shown (via scheduleAdhan's same-minute path, or a previous tick)
  // during this process lifetime.
  final Set<String> _firedAdhanKeys = <String>{};

  // Rescheduling cancels and re-adds alerts one by one, so two overlapping
  // runs (e.g. quick taps in the settings) could leave a mix of old and new.
  Future<void> _prayerAlertQueue = Future.value();

  Future<void> _enqueue(Future<void> Function() action) {
    final run = _prayerAlertQueue.then((_) => action());
    _prayerAlertQueue = run.catchError((_) {});
    return run;
  }

  Future<void> init({AppLocalizations? l10n}) async {
    // Timezone setup
    tz.initializeTimeZones();
    try {
      final String localTz = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(localTz));
    } catch (_) {
      // Fallback to device default if we fail to get timezone name
      // tz.local remains whatever timezone package defaults to
    }

    // Android draws only a small icon's alpha channel, so the full-colour
    // launcher icon would show up as a blank circle.
    const android = AndroidInitializationSettings('ic_stat_eslamy');
    const ios = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestSoundPermission: true,
      requestBadgePermission: true,
      defaultPresentAlert: true,
      defaultPresentBadge: true,
      defaultPresentSound: true,
    );
    const settings = InitializationSettings(android: android, iOS: ios);
    await _plugin.initialize(settings);
    // Ensure Android channel exists
    final androidImpl =
        _plugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >();
    if (l10n != null) {
      _dailyChannelName = l10n.notificationChannelDailyWerd;
      _dailyChannelDescription = l10n.notificationChannelDailyWerdDescription;
      _adhanChannelName = l10n.notificationChannelAdhan;
      _adhanChannelDescription = l10n.notificationChannelAdhanDescription;
      _prayerChannelName = l10n.notificationChannelPrayer;
      _prayerChannelDescription = l10n.notificationChannelPrayerDescription;
      _reminderChannelName = l10n.notificationChannelReminder;
      _reminderChannelDescription = l10n.notificationChannelReminderDescription;
      _messageChannelName = l10n.notificationChannelMessages;
      _messageChannelDescription = l10n.notificationChannelMessagesDescription;
    }
    if (androidImpl != null) {
      await androidImpl.createNotificationChannel(
        AndroidNotificationChannel(
          _dailyChannelId,
          _dailyChannelName,
          description: _dailyChannelDescription,
          importance: Importance.high,
        ),
      );
      await androidImpl.createNotificationChannel(
        AndroidNotificationChannel(
          _prayerChannelId,
          _prayerChannelName,
          description: _prayerChannelDescription,
          importance: Importance.high,
        ),
      );
      await androidImpl.createNotificationChannel(
        AndroidNotificationChannel(
          _reminderChannelId,
          _reminderChannelName,
          description: _reminderChannelDescription,
          importance: Importance.high,
        ),
      );
      await androidImpl.createNotificationChannel(
        AndroidNotificationChannel(
          messageChannelId,
          _messageChannelName,
          description: _messageChannelDescription,
          importance: Importance.high,
          sound: _messageSound,
        ),
      );
      // Drop every earlier channel id so none linger as dead entries in
      // system settings for installs upgrading from an older sound/audio
      // attributes version.
      await androidImpl.deleteNotificationChannel('adhan_calls');
      await androidImpl.deleteNotificationChannel('adhan_calls_v2');
    }
    _initialized = true;
  }

  // The native Android plugin guards requestNotificationsPermission,
  // requestExactAlarmsPermission, etc. with a single shared "request in
  // progress" flag and throws PlatformException(permissionRequestInProgress)
  // for any call that overlaps another — which happens easily here since
  // both the automatic scheduling in PrayerTimesNotifier and several
  // Settings page buttons all call requestPermissions() independently.
  // Coalesce concurrent calls onto the same in-flight request instead of
  // letting the second one hit that error.
  Future<bool>? _pendingPermissionRequest;

  Future<bool> requestPermissions() {
    final pending = _pendingPermissionRequest;
    if (pending != null) return pending;
    final request = _requestPermissions();
    _pendingPermissionRequest = request;
    request.whenComplete(() {
      if (identical(_pendingPermissionRequest, request)) {
        _pendingPermissionRequest = null;
      }
    });
    return request;
  }

  Future<bool> _requestPermissions() async {
    // Android 13+
    final androidImpl =
        _plugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >();
    bool androidGranted = true;
    if (androidImpl != null) {
      final granted = await androidImpl.requestNotificationsPermission();
      androidGranted = granted ?? true;
      // Android 12+ requires separate "Alarms & reminders" access for
      // exactAllowWhileIdle scheduling; without it, scheduleAdhan() would
      // silently degrade to inexact delivery. Send the user to the system
      // settings screen for it up front, same as the notification prompt.
      final canScheduleExact =
          await androidImpl.canScheduleExactNotifications();
      if (canScheduleExact == false) {
        await androidImpl.requestExactAlarmsPermission();
      }
    }

    final ios =
        _plugin
            .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin
            >();
    final mac =
        _plugin
            .resolvePlatformSpecificImplementation<
              MacOSFlutterLocalNotificationsPlugin
            >();
    if (ios != null) {
      final granted = await ios.requestPermissions(
        alert: true,
        badge: true,
        sound: true,
      );
      return (granted ?? false) && androidGranted;
    }
    if (mac != null) {
      final granted = await mac.requestPermissions(
        alert: true,
        badge: true,
        sound: true,
      );
      return (granted ?? false) && androidGranted;
    }
    return androidGranted; // Android result
  }

  /// Whether alerts can fire at their exact minute. Always true outside
  /// Android, which gates this behind "Alarms & reminders" access.
  Future<bool> canScheduleExactAlerts() async {
    final androidImpl =
        _plugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >();
    return await androidImpl?.canScheduleExactNotifications() ?? true;
  }

  Future<bool> areNotificationsEnabled() async {
    final androidImpl =
        _plugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >();
    if (androidImpl != null) {
      final enabled = await androidImpl.areNotificationsEnabled();
      return enabled ?? true;
    }
    // On iOS/macOS, if app didn't crash on permission request, assume enabled.
    return true;
  }

  Future<void> scheduleDaily({
    required TimeOfDay time,
    required String title,
    required String body,
    int id = 1001,
  }) async {
    if (!_initialized) {
      await init();
    }
    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      time.hour,
      time.minute,
    );
    if (scheduled.isBefore(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    final androidDetails = AndroidNotificationDetails(
      _dailyChannelId,
      _dailyChannelName,
      channelDescription: _dailyChannelDescription,
      importance: Importance.high,
      priority: Priority.high,
    );
    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );
    final details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    await _plugin.zonedSchedule(
      id,
      title,
      body,
      scheduled,
      details,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time,
    );
    if (kDebugMode) {
      final hh = time.hour.toString().padLeft(2, '0');
      final mm = time.minute.toString().padLeft(2, '0');
      debugPrint('Scheduled daily notification at $hh:$mm');
    }
  }

  /// Schedules one Adhan alert per prayer for each of [days] (date -> prayer
  /// name -> time, Sunrise excluded by the caller), so alerts keep firing even
  /// if the app isn't opened again for a while. Alerts scheduled earlier that
  /// are not part of [days] are cancelled.
  ///
  /// [preferences] decides each prayer's sound (or silence) and whether a
  /// reminder is also scheduled ahead of it.
  Future<void> scheduleAdhan({
    required Map<DateTime, Map<String, DateTime>> days,
    PrayerAlertPreferences preferences = const PrayerAlertPreferences(),
    AppLocalizations? l10n,
  }) => _enqueue(() => _scheduleAdhan(days, preferences, l10n));

  Future<void> _scheduleAdhan(
    Map<DateTime, Map<String, DateTime>> days,
    PrayerAlertPreferences preferences,
    AppLocalizations? l10n,
  ) async {
    if (!_initialized) {
      await init(l10n: l10n);
    }

    // Exact-alarm access can be off (never granted, or revoked later in
    // system settings) even though notification permission is granted.
    // Fall back to inexact delivery rather than let zonedSchedule throw and
    // have the alert vanish silently — a few minutes late beats never.
    final androidImpl =
        _plugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >();
    final canScheduleExact =
        await androidImpl?.canScheduleExactNotifications() ?? true;
    final scheduleMode =
        canScheduleExact
            ? AndroidScheduleMode.exactAllowWhileIdle
            : AndroidScheduleMode.inexactAllowWhileIdle;

    final now = DateTime.now();
    final activeIds = await _activeNotificationIds();
    final isIOS = defaultTargetPlatform == TargetPlatform.iOS;
    // Only prayers still to come count towards the iOS limits.
    final alerts = <int, (String, DateTime)>{
      for (final MapEntry(key: date, value: times) in days.entries)
        for (final name in _adhanPrayerNames)
          if (times[name] case final time?)
            if (preferences.modeFor(name) != PrayerAlertMode.off &&
                adhanDeliveryFor(time, now) != AdhanDelivery.skip &&
                (!isIOS || _isWithinDays(time, now, _iosAdhanDays)))
              _alertId(_adhanBaseId, date, name): (name, time),
    };
    final (:upcoming, :open) = _planReminders(
      days,
      preferences,
      now,
      canScheduleExact: canScheduleExact,
      limitDays: isIOS ? _iosReminderDays : null,
    );

    // Scheduling an id again replaces it, so only leftovers need cancelling.
    // An alert that is already showing is left alone, or opening the app would
    // cut off the adhan.
    final keep = {...alerts.keys, ...upcoming.keys, ...open};
    final leftovers = {
      ...(await _pendingPrayerAlertIds()),
      ...activeIds.where(_isReminderId),
    }.difference(keep);
    for (final id in leftovers) {
      await _plugin.cancel(id);
    }

    if (androidImpl != null) {
      await _syncAdhanChannels(
        androidImpl,
        preferences,
        l10n,
        adhanShowing: activeIds.any(_isAdhanId),
      );
    }
    await _scheduleReminders(upcoming, l10n);
    for (final MapEntry(key: notificationId, value: (name, time))
        in alerts.entries) {
      final details = _prayerDetails(name, preferences, l10n);
      switch (adhanDeliveryFor(time, now)) {
        case AdhanDelivery.skip:
          continue;
        case AdhanDelivery.showNow:
          // Same clock minute as the prayer — zonedSchedule would either
          // be in the past (plugin throws / OS drops it) or fire so late
          // in the minute that the user already thinks it missed. Show
          // immediately so "prayer time == now" actually notifies.
          final key = _adhanFiredKey(name, time);
          if (!_firedAdhanKeys.add(key)) continue;
          if (activeIds.contains(notificationId)) continue;
          await _plugin.show(
            notificationId,
            _adhanTitle(name, l10n),
            _adhanBody(name, time, l10n),
            details,
          );
          if (kDebugMode) {
            debugPrint('Adhan shown immediately for $name (current minute)');
          }
        case AdhanDelivery.schedule:
          final scheduled = tz.TZDateTime.from(time, tz.local);
          await _plugin.zonedSchedule(
            notificationId,
            _adhanTitle(name, l10n),
            _adhanBody(name, time, l10n),
            scheduled,
            details,
            uiLocalNotificationDateInterpretation:
                UILocalNotificationDateInterpretation.absoluteTime,
            androidScheduleMode: scheduleMode,
          );
          if (kDebugMode) {
            debugPrint('Adhan scheduled for $name at $scheduled');
          }
      }
    }
  }

  /// Makes the system settings list the adhans in use and no others. Removing
  /// a channel also removes its notification, so while an adhan may still be
  /// sounding that is left for the next time.
  Future<void> _syncAdhanChannels(
    AndroidFlutterLocalNotificationsPlugin android,
    PrayerAlertPreferences preferences,
    AppLocalizations? l10n, {
    required bool adhanShowing,
  }) async {
    final used = {
      for (final name in _adhanPrayerNames)
        if (preferences.modeFor(name) == PrayerAlertMode.adhan)
          preferences.soundFor(name),
    };
    for (final sound in AdhanSound.all) {
      if (used.contains(sound)) {
        await android.createNotificationChannel(
          AndroidNotificationChannel(
            sound.channelId,
            _adhanSoundChannelName(sound, l10n),
            description: _adhanChannelDescription,
            importance: Importance.max,
            playSound: true,
            sound: sound.androidSound,
            audioAttributesUsage: AudioAttributesUsage.alarm,
          ),
        );
      } else if (!adhanShowing) {
        await android.deleteNotificationChannel(sound.channelId);
      }
    }
  }

  String _adhanSoundChannelName(AdhanSound sound, AppLocalizations? l10n) {
    final voice = sound.voice.displayName(l10n?.localeName ?? 'en');
    final length = switch (sound.length) {
      AdhanLength.full => l10n?.adhanLengthFull ?? 'Full adhan',
      AdhanLength.takbeer => l10n?.adhanLengthTakbeer ?? 'Takbeer only',
    };
    return '$_adhanChannelName · $voice · $length';
  }

  bool _isWithinDays(DateTime time, DateTime now, int days) =>
      time.isBefore(now.add(Duration(days: days)));

  /// Works out the "prayer is approaching" reminders for [days].
  ///
  /// A reminder whose window is already [open] (reminder time passed, prayer
  /// still ahead) is left alone: it is probably on screen counting down, and
  /// cancelling it would take it away just because the app was opened.
  ///
  /// Without exact-alarm access there are none [upcoming]: Android may deliver
  /// an inexact alarm well after the prayer it was meant to announce.
  ({Map<int, (String, DateTime, DateTime)> upcoming, Set<int> open})
  _planReminders(
    Map<DateTime, Map<String, DateTime>> days,
    PrayerAlertPreferences preferences,
    DateTime now, {
    required bool canScheduleExact,
    required int? limitDays,
  }) {
    final upcoming = <int, (String, DateTime, DateTime)>{};
    final open = <int>{};
    for (final MapEntry(key: date, value: times) in days.entries) {
      for (final name in _adhanPrayerNames) {
        final time = times[name];
        if (time == null) continue;
        final remindAt = preferences.reminderTimeFor(name, time);
        if (remindAt == null || !time.isAfter(now)) continue;
        if (limitDays != null && !_isWithinDays(time, now, limitDays)) continue;
        final id = _alertId(_reminderBaseId, date, name);
        if (!remindAt.isAfter(now)) {
          open.add(id);
        } else if (canScheduleExact) {
          upcoming[id] = (name, time, remindAt);
        }
      }
    }
    return (upcoming: upcoming, open: open);
  }

  Future<void> _scheduleReminders(
    Map<int, (String, DateTime, DateTime)> upcoming,
    AppLocalizations? l10n,
  ) async {
    for (final MapEntry(key: id, value: (name, time, remindAt))
        in upcoming.entries) {
      await _plugin.zonedSchedule(
        id,
        _reminderTitle(name, l10n),
        _reminderBody(time, l10n),
        tz.TZDateTime.from(remindAt, tz.local),
        _reminderDetails(time, time.difference(remindAt)),
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      );
    }
  }

  /// The same prayer on the same [date] always gets the same id, whichever
  /// day it is scheduled on.
  int _alertId(int baseId, DateTime date, String name) {
    final day =
        DateTime.utc(date.year, date.month, date.day).millisecondsSinceEpoch ~/
        Duration.millisecondsPerDay;
    return baseId +
        (day % _idDayBlocks) * _adhanPrayerNames.length +
        _adhanPrayerNames.indexOf(name);
  }

  static final _idsPerKind = _idDayBlocks * _adhanPrayerNames.length;

  bool _isAdhanId(int id) =>
      id >= _adhanBaseId && id < _adhanBaseId + _idsPerKind;

  bool _isReminderId(int id) =>
      id >= _reminderBaseId && id < _reminderBaseId + _idsPerKind;

  Future<Set<int>> _pendingPrayerAlertIds() async => {
    for (final request in await _plugin.pendingNotificationRequests())
      if (_isAdhanId(request.id) || _isReminderId(request.id)) request.id,
  };

  /// Whether any prayer alert is waiting to fire.
  Future<bool> hasPrayerAlerts() async =>
      (await _pendingPrayerAlertIds()).isNotEmpty;

  /// If any of [date]'s prayers, given in [times], is in the current clock
  /// minute and has not already been shown this process, posts that Adhan
  /// notification now. Used while the app is open so a prayer boundary is not
  /// missed just because the OS scheduled alert was cancelled, delayed, or
  /// skipped.
  Future<void> notifyIfPrayerTimeNow({
    required DateTime date,
    required Map<String, DateTime> times,
    PrayerAlertPreferences preferences = const PrayerAlertPreferences(),
    AppLocalizations? l10n,
  }) => _enqueue(() => _notifyIfPrayerTimeNow(date, times, preferences, l10n));

  Future<void> _notifyIfPrayerTimeNow(
    DateTime date,
    Map<String, DateTime> times,
    PrayerAlertPreferences preferences,
    AppLocalizations? l10n,
  ) async {
    if (!_initialized) {
      await init(l10n: l10n);
    }
    final now = DateTime.now();
    final activeIds = await _activeNotificationIds();

    for (final name in _adhanPrayerNames) {
      final time = times[name];
      if (time == null || preferences.modeFor(name) == PrayerAlertMode.off) {
        continue;
      }
      if (adhanDeliveryFor(time, now) != AdhanDelivery.showNow) continue;
      final key = _adhanFiredKey(name, time);
      final id = _alertId(_adhanBaseId, date, name);
      if (_firedAdhanKeys.contains(key) || activeIds.contains(id)) {
        _firedAdhanKeys.add(key);
        continue;
      }
      _firedAdhanKeys.add(key);
      await _plugin.show(
        id,
        _adhanTitle(name, l10n),
        _adhanBody(name, time, l10n),
        _prayerDetails(name, preferences, l10n),
      );
      if (kDebugMode) {
        debugPrint('Adhan shown for $name (prayer time == current minute)');
      }
    }
  }

  /// Cancels all pending Adhan alerts and reminders, e.g. when the
  /// user turns Adhan Alerts off — otherwise already-scheduled alerts
  /// would keep firing until they naturally expire.
  Future<void> cancelAdhan() => _enqueue(_cancelAdhan);

  Future<void> _cancelAdhan() async {
    if (!_initialized) {
      await init();
    }
    final showing = await _activeNotificationIds();
    final ids = {
      ...(await _pendingPrayerAlertIds()),
      ...showing.where((id) => _isAdhanId(id) || _isReminderId(id)),
    };
    for (final id in ids) {
      await _plugin.cancel(id);
    }
    _firedAdhanKeys.clear();
  }

  Future<void> showNow({required String title, required String body}) async {
    if (!_initialized) {
      await init();
    }
    final androidDetails = AndroidNotificationDetails(
      _dailyChannelId,
      _dailyChannelName,
      channelDescription: _dailyChannelDescription,
      importance: Importance.high,
      priority: Priority.high,
    );
    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );
    final details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );
    await _plugin.show(2001, title, body, details);
  }

  /// Shows a push message that arrived while the app is open.
  Future<void> showMessage({
    required String title,
    required String body,
  }) async {
    if (!_initialized) {
      await init();
    }
    final androidDetails = AndroidNotificationDetails(
      messageChannelId,
      _messageChannelName,
      channelDescription: _messageChannelDescription,
      importance: Importance.high,
      priority: Priority.high,
      sound: _messageSound,
    );
    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );
    final details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );
    await _plugin.show(2002, title, body, details);
  }

  String _adhanFiredKey(String name, DateTime time) =>
      '$name-${time.year}-${time.month}-${time.day}';

  String _adhanTitle(String name, AppLocalizations? l10n) {
    final displayName = l10n == null ? name : _localizedPrayerName(l10n, name);
    return l10n?.adhanNotificationTitle(displayName) ?? 'Adhan — $name';
  }

  String _adhanBody(String name, DateTime time, AppLocalizations? l10n) {
    final displayName = l10n == null ? name : _localizedPrayerName(l10n, name);
    final body =
        l10n?.adhanNotificationBody(displayName) ??
        'It is time for $name prayer';
    return '$body · ${_clockTime(time, l10n)}';
  }

  String _reminderTitle(String name, AppLocalizations? l10n) {
    final displayName = l10n == null ? name : _localizedPrayerName(l10n, name);
    return l10n?.prayerReminderNotificationTitle(displayName) ??
        '$name prayer is approaching';
  }

  String _reminderBody(DateTime time, AppLocalizations? l10n) {
    final clock = _clockTime(time, l10n);
    return l10n?.prayerReminderNotificationBody(clock) ?? 'Adhan at $clock';
  }

  String _clockTime(DateTime t, AppLocalizations? l10n) {
    final hour = t.hour % 12 == 0 ? 12 : t.hour % 12;
    final minute = t.minute.toString().padLeft(2, '0');
    final period =
        t.hour >= 12 ? (l10n?.pmLabel ?? 'PM') : (l10n?.amLabel ?? 'AM');
    return '$hour:$minute $period';
  }

  NotificationDetails _prayerDetails(
    String prayer,
    PrayerAlertPreferences preferences,
    AppLocalizations? l10n,
  ) =>
      preferences.modeFor(prayer) == PrayerAlertMode.adhan
          ? _adhanDetails(preferences.soundFor(prayer), l10n)
          : _plainPrayerDetails();

  NotificationDetails _plainPrayerDetails() {
    return NotificationDetails(
      android: AndroidNotificationDetails(
        _prayerChannelId,
        _prayerChannelName,
        channelDescription: _prayerChannelDescription,
        importance: Importance.high,
        priority: Priority.high,
        category: AndroidNotificationCategory.reminder,
        visibility: NotificationVisibility.public,
      ),
      iOS: const DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
        interruptionLevel: InterruptionLevel.timeSensitive,
      ),
    );
  }

  /// On Android the reminder shows a live countdown to [prayerTime] and
  /// removes itself once [lead] is over, when the prayer's own alert arrives.
  /// iOS local notifications support neither, so there it is a plain alert.
  NotificationDetails _reminderDetails(DateTime prayerTime, Duration lead) {
    return NotificationDetails(
      android: AndroidNotificationDetails(
        _reminderChannelId,
        _reminderChannelName,
        channelDescription: _reminderChannelDescription,
        importance: Importance.high,
        priority: Priority.high,
        category: AndroidNotificationCategory.reminder,
        visibility: NotificationVisibility.public,
        when: prayerTime.millisecondsSinceEpoch,
        usesChronometer: true,
        chronometerCountDown: true,
        timeoutAfter: lead.inMilliseconds,
      ),
      iOS: const DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
        interruptionLevel: InterruptionLevel.timeSensitive,
      ),
    );
  }

  NotificationDetails _adhanDetails(AdhanSound sound, AppLocalizations? l10n) {
    return NotificationDetails(
      android: AndroidNotificationDetails(
        sound.channelId,
        _adhanSoundChannelName(sound, l10n),
        channelDescription: _adhanChannelDescription,
        importance: Importance.max,
        priority: Priority.max,
        // Only takes effect on Android <8 (no notification channels, so sound
        // isn't locked at channel-creation time there) — kept in sync with the
        // channel's own sound/audioAttributesUsage above for those devices.
        sound: sound.androidSound,
        audioAttributesUsage: AudioAttributesUsage.alarm,
        category: AndroidNotificationCategory.alarm,
        visibility: NotificationVisibility.public,
      ),
      iOS: const DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
        sound: 'adhan_call.caf',
        interruptionLevel: InterruptionLevel.timeSensitive,
      ),
    );
  }

  Future<Set<int>> _activeNotificationIds() async {
    try {
      final active = await _plugin.getActiveNotifications();
      return {
        for (final n in active)
          if (n.id != null) n.id!,
      };
    } catch (_) {
      return {};
    }
  }

  String _localizedPrayerName(AppLocalizations l10n, String prayerKey) {
    return switch (prayerKey) {
      'Fajr' => l10n.prayerFajr,
      'Sunrise' => l10n.prayerSunrise,
      'Dhuhr' => l10n.prayerDhuhr,
      'Asr' => l10n.prayerAsr,
      'Maghrib' => l10n.prayerMaghrib,
      'Isha' => l10n.prayerIsha,
      _ => prayerKey,
    };
  }
}
