import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/hijri/umm_al_qura.dart';
import '../../models/hijri_models.dart';
import '../../models/islamic_holiday.dart';
import '../../service/hijri_calendar_service.dart';

class UpcomingHoliday {
  final IslamicHoliday holiday;
  final DateTime date;
  final int daysRemaining;

  const UpcomingHoliday({
    required this.holiday,
    required this.date,
    required this.daysRemaining,
  });
}

class HijriCalendarState {
  final int viewMonth;
  final int viewYear;
  final List<HijriCalendarDay> monthDays;
  final HijriDate? todayHijri;
  final List<UpcomingHoliday> upcoming;

  const HijriCalendarState({
    required this.viewMonth,
    required this.viewYear,
    this.monthDays = const [],
    this.todayHijri,
    this.upcoming = const [],
  });
}

/// Every occasion's next date counted from [now], nearest first.
List<UpcomingHoliday> upcomingHolidays(
  HijriCalendarService service,
  DateTime now,
) {
  final today = service.hijriFor(now);
  return islamicHolidays.map((h) {
      final passedThisYear =
          h.hijriMonth < today.month ||
          (h.hijriMonth == today.month && h.hijriDay < today.day);
      final date = service.hijriToGregorian(
        day: h.hijriDay,
        month: h.hijriMonth,
        year: passedThisYear ? today.year + 1 : today.year,
      );
      return UpcomingHoliday(
        holiday: h,
        date: date,
        daysRemaining: daysBetween(now, date),
      );
    }).toList()
    ..sort((a, b) => a.daysRemaining.compareTo(b.daysRemaining));
}

class HijriCalendarNotifier extends StateNotifier<HijriCalendarState> {
  HijriCalendarNotifier(this._service)
    : super(
        _stateFor(
          _service,
          DateTime(DateTime.now().year, DateTime.now().month),
        ),
      );

  final HijriCalendarService _service;

  static HijriCalendarState _stateFor(
    HijriCalendarService service,
    DateTime viewMonth,
  ) {
    final now = DateTime.now();
    return HijriCalendarState(
      viewMonth: viewMonth.month,
      viewYear: viewMonth.year,
      monthDays: service.monthCalendar(
        gregorianMonth: viewMonth.month,
        gregorianYear: viewMonth.year,
      ),
      todayHijri: service.hijriFor(now),
      upcoming: upcomingHolidays(service, now),
    );
  }

  void goToMonth(int delta) {
    state = _stateFor(
      _service,
      DateTime(state.viewYear, state.viewMonth + delta),
    );
  }
}

final hijriCalendarProvider =
    StateNotifierProvider<HijriCalendarNotifier, HijriCalendarState>((ref) {
      return HijriCalendarNotifier(ref.watch(hijriCalendarServiceProvider));
    });
