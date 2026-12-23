import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/hijri/umm_al_qura.dart';
import '../../settings/presentation/controllers/hijri_adjustment_provider.dart';
import '../models/hijri_models.dart';

final hijriCalendarServiceProvider = Provider(
  (ref) => HijriCalendarService(adjustment: ref.watch(hijriAdjustmentProvider)),
);

/// Hijri dates from the bundled Umm al-Qura calendar, shifted by the user's
/// [adjustment].
class HijriCalendarService {
  const HijriCalendarService({this.adjustment = 0});

  final int adjustment;

  HijriDate hijriFor(DateTime date) {
    final hijri = UmmAlQura.fromGregorian(date, adjustment: adjustment);
    return HijriDate(day: hijri.day, month: hijri.month, year: hijri.year);
  }

  List<HijriCalendarDay> monthCalendar({
    required int gregorianMonth,
    required int gregorianYear,
  }) {
    final length = DateTime(gregorianYear, gregorianMonth + 1, 0).day;
    return List.generate(length, (i) {
      final date = DateTime(gregorianYear, gregorianMonth, i + 1);
      final hijri = hijriFor(date);
      return HijriCalendarDay(
        gregorian: date,
        hijriDay: hijri.day,
        hijriMonth: hijri.month,
        hijriYear: hijri.year,
      );
    });
  }

  /// Gregorian date a given Hijri day/month/year falls on — used to turn a
  /// holiday's fixed Hijri date into a countdown against today.
  DateTime hijriToGregorian({
    required int day,
    required int month,
    required int year,
  }) => UmmAlQura.toGregorian(year, month, day, adjustment: adjustment);
}
