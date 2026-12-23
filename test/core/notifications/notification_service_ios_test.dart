import 'package:eslamy/core/notifications/notification_service.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/upcoming_alert_days.dart';

/// Its own file because the notifications plugin picks its platform once, the
/// first time it is used.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('stays below the iOS limit of 64 pending notifications, with every '
      'adhan of the next nine days among them', () async {
    final scheduledIds = <int>[];
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      const MethodChannel('dexterous.com/flutter/local_notifications'),
      (call) async {
        if (call.method == 'zonedSchedule') {
          scheduledIds.add((call.arguments as Map)['id'] as int);
        }
        return switch (call.method) {
          'initialize' => true,
          'pendingNotificationRequests' ||
          'getActiveNotifications' => <Map<String, Object?>>[],
          _ => null,
        };
      },
    );
    messenger.setMockMethodCallHandler(
      const MethodChannel('flutter_timezone'),
      (call) async => 'UTC',
    );

    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    await NotificationService().scheduleAdhan(days: upcomingAlertDays());
    debugDefaultTargetPlatformOverride = null;

    expect(scheduledIds.where((id) => id < 3100), hasLength(45));
    expect(scheduledIds.where((id) => id >= 3100), hasLength(10));
  });
}
