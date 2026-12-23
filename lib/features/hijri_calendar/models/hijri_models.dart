class HijriDate {
  final int day;
  final int month;
  final int year;

  const HijriDate({required this.day, required this.month, required this.year});
}

/// One Gregorian-calendar cell paired with its Hijri equivalent.
class HijriCalendarDay {
  final DateTime gregorian;
  final int hijriDay;
  final int hijriMonth;
  final int hijriYear;

  const HijriCalendarDay({
    required this.gregorian,
    required this.hijriDay,
    required this.hijriMonth,
    required this.hijriYear,
  });
}
