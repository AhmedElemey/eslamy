import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_timezone/flutter_timezone.dart';

import '../../../core/hijri/umm_al_qura.dart';
import '../../settings/service/settings_database.dart';
import '../models/prayer_times.dart';
import 'calculation_method.dart';
import 'prayer_calculator.dart';

final prayerTimesServiceProvider = Provider((ref) => PrayerTimesService());

/// Everything needed to work out the prayer times of any day at one place.
class PrayerTimesConfig {
  const PrayerTimesConfig({
    required this.latitude,
    required this.longitude,
    required this.method,
    this.hijriAdjustment = 0,
  });

  final double latitude;
  final double longitude;
  final CalculationMethod method;

  /// See [UmmAlQura].
  final int hijriAdjustment;

  DailyPrayerTimes timesFor(DateTime day) {
    final hijri = UmmAlQura.fromGregorian(day, adjustment: hijriAdjustment);
    final times = PrayerCalculator.timesFor(
      day: day,
      latitude: latitude,
      longitude: longitude,
      method: method,
      isRamadan: hijri.month == 9,
    );
    return DailyPrayerTimes(
      date: day,
      prayers: [
        for (final MapEntry(:key, :value) in times.entries)
          PrayerTime(name: key, time: value),
      ],
      hijriDay: hijri.day,
      hijriMonth: hijri.month,
      hijriYear: hijri.year,
    );
  }

  /// What [NotificationService.scheduleAdhan] needs for the coming [days].
  ///
  /// Starts yesterday: far north in summer, Isha can fall after midnight and
  /// still be ahead.
  Map<DateTime, Map<String, DateTime>> alertDays(int days) {
    final now = DateTime.now();
    return {
      for (var i = -1; i < days; i++)
        if (DateTime(now.year, now.month, now.day + i) case final day)
          day: timesFor(day).alertTimes,
    };
  }
}

class PrayerTimesService {
  Future<PrayerTimesConfig> configFor(double latitude, double longitude) async {
    return PrayerTimesConfig(
      latitude: latitude,
      longitude: longitude,
      method: calculationMethodById(
        calculationMethodFor(await _deviceTimezone()),
      ),
      hijriAdjustment: await SettingsDatabase().getHijriAdjustment(),
    );
  }

  Future<String?> _deviceTimezone() async {
    try {
      return await FlutterTimezone.getLocalTimezone();
    } catch (_) {
      return null; // Falls back to the default calculation method.
    }
  }
}
