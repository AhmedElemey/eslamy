import 'package:eslamy/core/hijri/umm_al_qura.dart';
import 'package:eslamy/features/hijri_calendar/presentation/controllers/hijri_calendar_providers.dart';
import 'package:eslamy/features/hijri_calendar/service/hijri_calendar_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('UmmAlQura', () {
    // Published by api.aladhan.com.
    final published = {
      DateTime(2026, 12, 23): (year: 1448, month: 7, day: 14),
      DateTime(2027, 2, 1): (year: 1448, month: 8, day: 24),
      DateTime(2027, 2, 8): (year: 1448, month: 9, day: 1),
      DateTime(2027, 2, 28): (year: 1448, month: 9, day: 21),
      DateTime(2027, 4, 15): (year: 1448, month: 11, day: 8),
      DateTime(2027, 6, 21): (year: 1449, month: 1, day: 16),
      DateTime(2027, 8, 5): (year: 1449, month: 3, day: 3),
      DateTime(2027, 10, 15): (year: 1449, month: 5, day: 15),
    };

    test('matches published dates in both directions', () {
      published.forEach((date, hijri) {
        expect(UmmAlQura.fromGregorian(date), hijri);
        expect(UmmAlQura.toGregorian(hijri.year, hijri.month, hijri.day), date);
      });
    });

    test('an adjustment moves the Hijri date ahead and the month start '
        'back', () {
      expect(UmmAlQura.fromGregorian(DateTime(2027, 2, 7), adjustment: 1), (
        year: 1448,
        month: 9,
        day: 1,
      ));
      expect(
        UmmAlQura.toGregorian(1448, 9, 1, adjustment: 1),
        DateTime(2027, 2, 7),
      );
    });

    test('every day of the table converts back to itself', () {
      for (
        var date = DateTime.utc(2023, 7, 19);
        date.year < 2077;
        date = date.add(const Duration(days: 1))
      ) {
        final h = UmmAlQura.fromGregorian(date);
        final back = UmmAlQura.toGregorian(h.year, h.month, h.day);
        expect(daysBetween(date, back), 0);
      }
    });

    test('dates outside the table do not throw', () {
      UmmAlQura.fromGregorian(DateTime(1990));
      UmmAlQura.fromGregorian(DateTime(2100));
      UmmAlQura.toGregorian(1600, 1, 1);
    });
  });

  test('month calendar covers the whole Gregorian month', () {
    final days = const HijriCalendarService().monthCalendar(
      gregorianMonth: 2,
      gregorianYear: 2027,
    );
    expect(days, hasLength(28));
    expect(days[6].hijriDay, 30);
    expect(days[7].hijriDay, 1);
    expect(days[7].hijriMonth, 9);
    expect(days[7].gregorian, DateTime(2027, 2, 8));
  });

  test('calendar opens on this month, lists upcoming occasions soonest first '
      'and pages across years', () {
    final notifier = HijriCalendarNotifier(const HijriCalendarService());
    addTearDown(notifier.dispose);
    final now = DateTime.now();
    expect(notifier.state.viewMonth, now.month);
    expect(notifier.state.todayHijri, isNotNull);
    final remaining = notifier.state.upcoming.map((u) => u.daysRemaining);
    expect(remaining, hasLength(8));
    expect(remaining, everyElement(inInclusiveRange(0, 356)));
    expect(remaining, [...remaining]..sort());

    notifier.goToMonth(12);
    expect(notifier.state.viewYear, now.year + 1);
    expect(notifier.state.viewMonth, now.month);
  });
}
