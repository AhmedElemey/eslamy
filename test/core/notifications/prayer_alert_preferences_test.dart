import 'package:eslamy/core/notifications/prayer_alert_preferences.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('modes survive a round trip through storage', () {
    const prefs = PrayerAlertPreferences(
      modes: {
        'Fajr': PrayerAlertMode.off,
        'Isha': PrayerAlertMode.notification,
      },
    );
    expect(
      PrayerAlertPreferences.decodeModes(prefs.encodeModes()),
      prefs.modes,
    );
  });

  test('missing or unreadable modes fall back to the adhan', () {
    for (final stored in [null, '', 'Fajr', 'Fajr:loud', 'Brunch:off']) {
      final prefs = PrayerAlertPreferences(
        modes: PrayerAlertPreferences.decodeModes(stored),
      );
      expect(prefs.modeFor('Fajr'), PrayerAlertMode.adhan, reason: '$stored');
    }
  });
}
