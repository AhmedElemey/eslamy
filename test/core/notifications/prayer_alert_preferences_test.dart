import 'dart:io';

import 'package:eslamy/core/notifications/adhan_sound.dart';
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

  test('a prayer keeps its own adhan until it goes back to the general '
      'one', () {
    const takbeer = AdhanSound(length: AdhanLength.takbeer);
    final prefs = const PrayerAlertPreferences().withPrayerSound(
      'Fajr',
      takbeer,
    );
    expect(
      PrayerAlertPreferences.decodePrayerSounds(prefs.encodePrayerSounds()),
      {'Fajr': takbeer},
    );
    expect(prefs.soundFor('Fajr'), takbeer);
    expect(prefs.soundFor('Isha'), const AdhanSound());
    expect(
      prefs.withPrayerSound('Fajr', null).soundFor('Fajr'),
      const AdhanSound(),
    );
  });

  test('unreadable adhan sounds are dropped', () {
    expect(
      PrayerAlertPreferences.decodePrayerSounds(
        'Fajr,Fajr:nobody:full,Brunch:alafasy:full,Asr:alafasy:takbeer',
      ),
      {'Asr': const AdhanSound(length: AdhanLength.takbeer)},
    );
    for (final stored in [null, '', 'alafasy', 'nobody:full', 'alafasy:x']) {
      expect(AdhanSound.tryDecode(stored), isNull, reason: '$stored');
    }
  });

  // A missing one would leave the prayer silent.
  test('every bundled adhan has its recording in the Android app', () {
    for (final sound in AdhanSound.all.where((s) => s.voice.isBundled)) {
      final path = 'android/app/src/main/res/raw/${sound.androidResource}.mp3';
      expect(File(path).existsSync(), isTrue, reason: path);
    }
    expect(
      AdhanSound.all.map((s) => s.channelId).toSet(),
      hasLength(AdhanSound.all.length),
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
