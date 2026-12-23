import '../../../core/hijri/umm_al_qura.dart';
import '../../prayer_times/service/prayer_times_service.dart';

/// One row of the imsakiya.
class RamadanDay {
  const RamadanDay({
    required this.number,
    required this.date,
    required this.imsak,
    required this.times,
  });

  final int number;
  final DateTime date;
  final DateTime imsak;

  /// All six times by name, as in `DailyPrayerTimes.prayers`.
  final Map<String, DateTime> times;

  DateTime get iftar => times['Maghrib']!;
}

enum RamadanMoment { imsak, iftar }

/// The current Ramadan, or the next one when it isn't Ramadan.
class RamadanSchedule {
  const RamadanSchedule({required this.hijriYear, required this.days});

  factory RamadanSchedule.around(
    DateTime now,
    PrayerTimesConfig config, {
    required int imsakMinutes,
  }) {
    final adjustment = config.hijriAdjustment;
    final today = UmmAlQura.fromGregorian(now, adjustment: adjustment);
    final year = today.month > 9 ? today.year + 1 : today.year;
    return RamadanSchedule(
      hijriYear: year,
      days: List.generate(UmmAlQura.monthLength(year, 9), (i) {
        final date = UmmAlQura.toGregorian(
          year,
          9,
          i + 1,
          adjustment: adjustment,
        );
        final times = {
          for (final p in config.timesFor(date).prayers) p.name: p.time,
        };
        return RamadanDay(
          number: i + 1,
          date: date,
          imsak: times['Fajr']!.subtract(Duration(minutes: imsakMinutes)),
          times: times,
        );
      }),
    );
  }

  final int hijriYear;
  final List<RamadanDay> days;

  /// Days left until the first fast, 0 once it has started.
  int daysUntilStart(DateTime now) {
    final days = daysBetween(now, this.days.first.date);
    return days < 0 ? 0 : days;
  }

  RamadanDay? dayOn(DateTime now) {
    final index = daysBetween(days.first.date, now);
    return index < 0 || index >= days.length ? null : days[index];
  }

  /// The next imsak or iftar to count down to. Starts at sunset before the
  /// first fast, when Ramadan begins, and is null outside the month.
  ({RamadanMoment moment, DateTime time})? nextMoment(DateTime now) {
    final first = days.first.date;
    final eve = DateTime(first.year, first.month, first.day - 1);
    if (now.isBefore(eve)) return null;
    // Sunset barely moves from one day to the next, so the first day's stands
    // in for the eve's.
    final sunset = days.first.iftar;
    if (now.isBefore(
      DateTime(eve.year, eve.month, eve.day, sunset.hour, sunset.minute),
    )) {
      return null;
    }
    for (final day in days) {
      if (now.isBefore(day.imsak)) {
        return (moment: RamadanMoment.imsak, time: day.imsak);
      }
      if (now.isBefore(day.iftar)) {
        return (moment: RamadanMoment.iftar, time: day.iftar);
      }
    }
    return null;
  }
}
