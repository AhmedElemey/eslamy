import 'package:eslamy/core/notifications/notification_service.dart';
import 'package:eslamy/core/notifications/prayer_alert_preferences.dart';

/// All five prayers on every day that alerts are scheduled for, the first one
/// an hour from now.
Map<DateTime, Map<String, DateTime>> upcomingAlertDays() {
  final now = DateTime.now();
  return {
    for (var i = 0; i < NotificationService.scheduledDays; i++)
      DateTime(now.year, now.month, now.day + i): {
        for (final (j, name) in PrayerAlertPreferences.prayerNames.indexed)
          name: now.add(Duration(days: i, hours: 1 + j)),
      },
  };
}
