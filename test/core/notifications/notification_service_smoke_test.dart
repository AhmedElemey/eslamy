import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' show DateUtils;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:eslamy/core/notifications/adhan_sound.dart';
import 'package:eslamy/core/notifications/notification_service.dart';
import 'package:eslamy/core/notifications/prayer_alert_preferences.dart';

import '../../support/upcoming_alert_days.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final calls = <MethodCall>[];
  var exactAlarmsAllowed = true;
  var pendingIds = <int>[];
  var activeIds = <int>[];
  final today = DateUtils.dateOnly(DateTime.now());

  const pluginChannel = MethodChannel(
    'dexterous.com/flutter/local_notifications',
  );
  const timezoneChannel = MethodChannel('flutter_timezone');

  setUp(() {
    calls.clear();
    pendingIds = [];
    activeIds = [];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(pluginChannel, (call) async {
          calls.add(call);
          switch (call.method) {
            case 'initialize':
              return true;
            case 'createNotificationChannel':
              return null;
            case 'deleteNotificationChannel':
              return null;
            case 'show':
              return null;
            case 'cancel':
              return null;
            case 'zonedSchedule':
              return null;
            case 'pendingNotificationRequests':
              return [
                for (final id in pendingIds) <String, Object?>{'id': id},
              ];
            case 'getActiveNotifications':
              return [
                for (final id in activeIds) <String, Object?>{'id': id},
              ];
            case 'canScheduleExactNotifications':
              return exactAlarmsAllowed;
            default:
              return null;
          }
        });
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(timezoneChannel, (call) async {
          if (call.method == 'getLocalTimezone') return 'UTC';
          return null;
        });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(pluginChannel, null);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(timezoneChannel, null);
  });

  test(
    'init() sends the ic_stat_eslamy small icon to the platform side',
    () async {
      await NotificationService().init();

      final initializeCall = calls.firstWhere((c) => c.method == 'initialize');
      expect(
        (initializeCall.arguments as Map)['defaultIcon'],
        'ic_stat_eslamy',
      );

      final channelCalls =
          calls.where((c) => c.method == 'createNotificationChannel').toList();
      expect(channelCalls.map((c) => (c.arguments as Map)['id']), [
        'daily_werd_v2',
        'prayer_time_v1',
        'prayer_reminder_v1',
        'messages_v1',
      ]);
    },
  );

  test('init() drops the channels of earlier versions', () async {
    await NotificationService().init();
    final deletedChannelIds =
        calls
            .where((c) => c.method == 'deleteNotificationChannel')
            .map((c) => c.arguments)
            .toList();
    expect(deletedChannelIds, containsAll(['adhan_calls', 'adhan_calls_v2']));
  });

  test('the Adhan channel has the full adhan recording as its '
      'sound and alarm-style audio attributes, so it plays in full and is not '
      'silenced by the notification volume/DND the way a short notification '
      'blip would be', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    await NotificationService().scheduleAdhan(days: const {});
    debugDefaultTargetPlatformOverride = null;

    final adhanChannelCall = calls.firstWhere(
      (c) =>
          c.method == 'createNotificationChannel' &&
          (c.arguments as Map)['id'] == 'adhan_calls_v3',
    );
    final args = adhanChannelCall.arguments as Map;
    expect(args['sound'], 'adhan_full');
    expect(
      args['soundSource'],
      0,
    ); // AndroidNotificationSoundSource.rawResource
    expect(args['audioAttributesUsage'], 4); // AudioAttributesUsage.alarm
  });

  test('showNow() fires a show call without throwing', () async {
    await NotificationService().showNow(title: 'Test', body: 'Body');
    final showCall = calls.firstWhere((c) => c.method == 'show');
    expect(showCall.arguments['title'], 'Test');
    expect(showCall.arguments['body'], 'Body');
  });

  test('push messages use their own channel and sound, which the manifest '
      'names too', () async {
    await NotificationService().showMessage(title: 'Test', body: 'Body');
    final showCall = calls.firstWhere((c) => c.method == 'show');
    final android = showCall.arguments['platformSpecifics'] as Map;
    expect(android['channelId'], NotificationService.messageChannelId);
    expect(android['sound'], 'message_sound');
    expect(
      File('android/app/src/main/res/raw/message_sound.mp3').existsSync(),
      isTrue,
    );
    expect(
      File('android/app/src/main/AndroidManifest.xml').readAsStringSync(),
      contains('android:value="${NotificationService.messageChannelId}"'),
    );
  });

  test('requestPermissions() coalesces concurrent calls instead of racing the '
      'native plugin (which throws permissionRequestInProgress for overlapping '
      'requests)', () async {
    var permissionCallCount = 0;
    var requestInProgress = false;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(pluginChannel, (call) async {
          calls.add(call);
          switch (call.method) {
            case 'initialize':
              return true;
            case 'createNotificationChannel':
            case 'deleteNotificationChannel':
              return null;
            case 'requestNotificationsPermission':
              permissionCallCount++;
              if (requestInProgress) {
                throw PlatformException(
                  code: 'permissionRequestInProgress',
                  message: 'Another permission request is already in progress',
                );
              }
              requestInProgress = true;
              await Future<void>.delayed(const Duration(milliseconds: 20));
              requestInProgress = false;
              return true;
            case 'canScheduleExactNotifications':
              return true;
            default:
              return null;
          }
        });

    await NotificationService().init();
    final results = await Future.wait([
      NotificationService().requestPermissions(),
      NotificationService().requestPermissions(),
    ]);

    expect(results, [true, true]);
    expect(permissionCallCount, 1);
  });

  test('scheduleAdhan shows immediately when a prayer is in the current minute '
      'instead of skipping it as already past', () async {
    await NotificationService().init();
    await NotificationService().cancelAdhan();
    calls.removeWhere((c) => c.method == 'cancel');

    final now = DateTime.now();
    final thisMinute = DateTime(
      now.year,
      now.month,
      now.day,
      now.hour,
      now.minute,
    );
    final later = thisMinute.add(const Duration(hours: 3));

    await NotificationService().scheduleAdhan(
      days: {
        today: {'Fajr': thisMinute, 'Isha': later},
      },
    );

    final showCalls = calls.where((c) => c.method == 'show').toList();
    expect(showCalls, isNotEmpty);
    expect(showCalls.first.arguments['title'], 'Adhan — Fajr');

    final scheduled = calls.where((c) => c.method == 'zonedSchedule').toList();
    expect(
      scheduled.any((c) => (c.arguments as Map)['title'] == 'Adhan — Isha'),
      isTrue,
    );
  });

  test('notifyIfPrayerTimeNow does not re-show an Adhan already posted this '
      'minute', () async {
    await NotificationService().init();
    await NotificationService().cancelAdhan();
    calls.clear();

    final now = DateTime.now();
    final thisMinute = DateTime(
      now.year,
      now.month,
      now.day,
      now.hour,
      now.minute,
    );

    await NotificationService().scheduleAdhan(
      days: {
        today: {'Dhuhr': thisMinute},
      },
    );
    final showsAfterSchedule = calls.where((c) => c.method == 'show').length;

    await NotificationService().notifyIfPrayerTimeNow(
      date: today,
      times: {'Dhuhr': thisMinute},
    );
    expect(calls.where((c) => c.method == 'show').length, showsAfterSchedule);
  });

  group('prayer alert preferences', () {
    // Far enough ahead that no lead time or slow test run reaches it.
    final prayer = DateTime.now().add(const Duration(hours: 3));

    List<Map> scheduledCalls() =>
        calls
            .where((c) => c.method == 'zonedSchedule')
            .map((c) => c.arguments as Map)
            .toList();
    String channelOf(Map args) =>
        (args['platformSpecifics'] as Map)['channelId'] as String;

    Future<void> schedule(
      PrayerAlertPreferences preferences, {
      DateTime? at,
    }) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      await NotificationService().init();
      calls.clear();
      await NotificationService().scheduleAdhan(
        days: {
          today: {'Asr': at ?? prayer},
        },
        preferences: preferences,
      );
      debugDefaultTargetPlatformOverride = null;
    }

    test('reminds one minute ahead by default, counting down to the '
        'prayer', () async {
      await schedule(const PrayerAlertPreferences());

      final reminder = scheduledCalls().singleWhere(
        (a) => channelOf(a) == 'prayer_reminder_v1',
      );
      final android = reminder['platformSpecifics'] as Map;
      expect(android['when'], prayer.millisecondsSinceEpoch);
      expect(android['chronometerCountDown'], isTrue);
      expect(android['timeoutAfter'], 60000);
      expect(
        DateTime.parse('${reminder['scheduledDateTime']}Z'),
        predicate<DateTime>(
          (d) =>
              prayer.toUtc().difference(d).inSeconds >= 60 &&
              prayer.toUtc().difference(d).inSeconds <= 61,
        ),
      );
      expect(scheduledCalls().map(channelOf), contains('adhan_calls_v3'));
    });

    test('notification mode uses the plain sound channel', () async {
      await schedule(
        const PrayerAlertPreferences(
          modes: {'Asr': PrayerAlertMode.notification},
          reminderMinutes: 0,
        ),
      );
      expect(scheduledCalls().map(channelOf), ['prayer_time_v1']);
    });

    test('a prayer with its own adhan uses that sound, and only the adhans in '
        'use keep a channel', () async {
      const takbeer = AdhanSound(length: AdhanLength.takbeer);
      const preferences = PrayerAlertPreferences(
        reminderMinutes: 0,
        prayerSounds: {'Asr': takbeer},
      );
      await schedule(preferences);
      final android = scheduledCalls().single['platformSpecifics'] as Map;
      expect(android['channelId'], takbeer.channelId);
      expect(android['sound'], 'adhan_alafasy_takbeer');
      expect(android['audioAttributesUsage'], 4);
      Iterable<Object?> deleted() => calls
          .where((c) => c.method == 'deleteNotificationChannel')
          .map((c) => c.arguments);
      expect(deleted(), isNot(contains('adhan_calls_v3')));
      expect(deleted(), isNot(contains(takbeer.channelId)));

      await schedule(preferences.withSound(takbeer));
      expect(deleted(), contains('adhan_calls_v3'));

      // Deleting a channel would cut off an adhan that is sounding.
      activeIds = [3000];
      await schedule(preferences.withSound(takbeer));
      expect(deleted(), isEmpty);
    });

    test('a prayer switched off gets neither alert nor reminder', () async {
      await schedule(
        const PrayerAlertPreferences(modes: {'Asr': PrayerAlertMode.off}),
      );
      expect(scheduledCalls(), isEmpty);
    });

    test('a reminder that is already counting down is not cancelled, but '
        'leftover alerts are', () async {
      await schedule(const PrayerAlertPreferences(reminderMinutes: 30));
      final ids = {
        for (final call in scheduledCalls()) channelOf(call): call['id'] as int,
      };
      final openReminder = ids['prayer_reminder_v1']!;
      final leftover = ids['adhan_calls_v3']! + 1;

      activeIds = [openReminder];
      pendingIds = [ids['adhan_calls_v3']!, leftover, 1001];
      await schedule(
        const PrayerAlertPreferences(reminderMinutes: 30),
        at: DateTime.now().add(const Duration(minutes: 10)),
      );
      expect(
        calls
            .where((c) => c.method == 'cancel')
            .map((c) => (c.arguments as Map)['id']),
        [leftover],
      );
      expect(scheduledCalls().map(channelOf), ['adhan_calls_v3']);
    });

    test('an adhan that is already sounding is neither cancelled nor '
        'restarted', () async {
      await schedule(const PrayerAlertPreferences());
      final adhan =
          scheduledCalls().singleWhere(
                (a) => channelOf(a) == 'adhan_calls_v3',
              )['id']
              as int;
      await NotificationService().cancelAdhan();
      activeIds = [adhan];
      await schedule(const PrayerAlertPreferences(), at: DateTime.now());
      expect(
        calls.where((c) => c.method == 'cancel' || c.method == 'show'),
        isEmpty,
      );
    });

    test('ten days get an adhan and a reminder each, all with their own '
        'id', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      await NotificationService().init();
      calls.clear();
      await NotificationService().scheduleAdhan(days: upcomingAlertDays());
      debugDefaultTargetPlatformOverride = null;
      expect(scheduledCalls(), hasLength(100));
      expect(scheduledCalls().map((a) => a['id']).toSet(), hasLength(100));
    });

    test('no reminder without exact-alarm access, as it could come after the '
        'prayer', () async {
      exactAlarmsAllowed = false;
      addTearDown(() => exactAlarmsAllowed = true);
      await schedule(const PrayerAlertPreferences());
      expect(scheduledCalls().map(channelOf), ['adhan_calls_v3']);
    });
  });
}
