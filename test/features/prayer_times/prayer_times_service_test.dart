import 'package:eslamy/features/prayer_times/service/calculation_method.dart';
import 'package:eslamy/features/prayer_times/service/prayer_calculator.dart';
import 'package:eslamy/features/prayer_times/service/prayer_times_service.dart';
import 'package:flutter_test/flutter_test.dart';

/// Times published by api.aladhan.com, the source the app used before, for
/// (name, method, latitude, longitude, UTC offset, date).
final _published = {
  ('Cairo', 5, 30.0444, 31.2357, 2, DateTime(2027, 2, 1)):
      '05:17 06:46 12:09 15:09 17:32 18:51',
  ('Cairo', 5, 30.0444, 31.2357, 2, DateTime(2027, 2, 8)):
      '05:13 06:41 12:09 15:14 17:38 18:57',
  ('Cairo', 5, 30.0444, 31.2357, 2, DateTime(2027, 2, 28)):
      '04:56 06:23 12:08 15:24 17:53 19:10',
  // Isha is two hours after Maghrib in Ramadan, not 90 minutes.
  ('Makkah', 4, 21.4225, 39.8262, 3, DateTime(2027, 2, 15)):
      '05:34 06:52 12:35 15:51 18:18 20:18',
  ('Doha', 10, 25.2854, 51.5310, 3, DateTime(2027, 2, 15)):
      '04:52 06:09 11:48 15:01 17:27 18:57',
  ('Kuwait', 9, 29.3759, 47.9774, 3, DateTime(2027, 4, 15)):
      '04:00 05:22 11:48 15:21 18:14 19:35',
  ('Dubai', 16, 25.2048, 55.2708, 4, DateTime(2027, 4, 15)):
      '04:37 05:57 12:22 15:47 18:44 20:01',
  ('Amman', 23, 31.9539, 35.9106, 3, DateTime(2027, 10, 15)):
      '05:18 06:39 12:22 15:38 18:10 19:26',
  ('Casablanca', 21, 33.5731, -7.5898, 0, DateTime(2027, 4, 15)):
      '04:28 06:00 12:35 16:08 19:06 20:23',
  ('Algiers', 19, 36.7538, 3.0588, 1, DateTime(2027, 4, 15)):
      '04:43 06:14 12:48 16:28 19:22 20:48',
  ('Tunis', 18, 36.8065, 10.1815, 1, DateTime(2027, 4, 15)):
      '04:14 05:46 12:19 15:59 18:53 20:25',
  ('Istanbul', 13, 41.0082, 28.9784, 3, DateTime(2027, 4, 15)):
      '04:47 06:19 13:09 16:51 19:50 21:16',
  ('Karachi', 1, 24.8607, 67.0011, 5, DateTime(2027, 4, 15)):
      '04:52 06:10 12:32 16:00 18:54 20:13',
  ('Kuala Lumpur', 17, 3.1390, 101.6869, 8, DateTime(2027, 4, 15)):
      '05:50 07:08 13:13 16:27 19:19 20:29',
  ('Singapore', 11, 1.3521, 103.8198, 8, DateTime(2027, 4, 15)):
      '05:43 07:01 13:05 16:20 19:09 20:19',
  ('Jakarta', 20, -6.2088, 106.8456, 7, DateTime(2027, 8, 5)):
      '04:43 06:03 11:59 15:20 17:55 19:07',
  ('Paris', 12, 48.8566, 2.3522, 2, DateTime(2027, 4, 15)):
      '05:47 07:00 13:51 17:37 20:42 21:56',
  ('Moscow', 14, 55.7558, 37.6173, 3, DateTime(2027, 6, 21)):
      '02:01 03:45 12:31 17:03 21:18 22:55',
  // So far north that Fajr and Isha are capped to a share of the night.
  ('London', 3, 51.5074, -0.1278, 1, DateTime(2027, 6, 21)):
      '02:31 04:43 13:02 17:25 21:21 23:27',
  ('New York', 2, 40.7128, -74.0060, -5, DateTime(2026, 12, 23)):
      '05:55 07:17 11:55 14:15 16:33 17:55',
};

int _minutes(DateTime time, int utcOffset) {
  final local = time.toUtc().add(Duration(hours: utcOffset));
  return local.hour * 60 + local.minute;
}

void main() {
  for (final MapEntry(
        key: (city, method, latitude, longitude, utcOffset, date),
        value: published,
      )
      in _published.entries) {
    test('matches the published times in $city on $date', () {
      final times =
          PrayerTimesConfig(
            latitude: latitude,
            longitude: longitude,
            method: calculationMethodById(method),
          ).timesFor(date).prayers;
      expect(times.map((p) => p.name), [
        'Fajr',
        'Sunrise',
        'Dhuhr',
        'Asr',
        'Maghrib',
        'Isha',
      ]);
      for (final (i, clock) in published.split(' ').indexed) {
        final [hour, minute] = clock.split(':').map(int.parse).toList();
        expect(
          _minutes(times[i].time, utcOffset),
          // See PrayerCalculator for why Asr differs.
          closeTo(hour * 60 + minute, times[i].name == 'Asr' ? 2 : 0),
          reason: '${times[i].name} should be $clock',
        );
      }
    });
  }

  test('places where the sun does not set or rise still get times in '
      'order', () {
    for (final date in [DateTime(2027, 6, 21), DateTime(2027, 12, 21)]) {
      for (final latitude in [69.65, 78.22, -77.85, 90.0]) {
        final times =
            PrayerCalculator.timesFor(
              day: date,
              latitude: latitude,
              longitude: 18.95,
              method: calculationMethodById(3),
            ).values.toList();
        expect(times, [...times]..sort(), reason: '$latitude on $date');
      }
    }
  });

  test('alert days start yesterday and leave out Sunrise', () {
    final days = PrayerTimesConfig(
      latitude: 30.0444,
      longitude: 31.2357,
      method: calculationMethodById(5),
    ).alertDays(10);
    final now = DateTime.now();
    expect(days.keys.first, DateTime(now.year, now.month, now.day - 1));
    expect(days, hasLength(11));
    expect(days.values.first.keys, ['Fajr', 'Dhuhr', 'Asr', 'Maghrib', 'Isha']);
  });

  test('qibla points to Makkah', () {
    expect(
      PrayerCalculator.qiblaDirection(30.0444, 31.2357),
      closeTo(136.137, 0.01), // Published by api.aladhan.com.
    );
    expect(
      PrayerCalculator.qiblaDirection(21.4225, 45),
      closeTo(270, 2), // East of Makkah.
    );
  });

  test('calculation method follows the country, else Muslim World League', () {
    expect(calculationMethodFor('Africa/Cairo'), 5);
    expect(calculationMethodFor('Asia/Riyadh'), 4);
    expect(calculationMethodFor('Europe/Rome'), 3);
    expect(calculationMethodFor(null), 3);
  });
}
