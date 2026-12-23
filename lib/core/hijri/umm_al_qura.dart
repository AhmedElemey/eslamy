/// A date in the Hijri calendar.
typedef HijriYmd = ({int year, int month, int day});

/// Whole calendar days from [from] to [to], whatever their times of day and
/// any daylight saving change in between.
int daysBetween(DateTime from, DateTime to) =>
    DateTime.utc(
      to.year,
      to.month,
      to.day,
    ).difference(DateTime.utc(from.year, from.month, from.day)).inDays;

/// Offline Hijri conversion using the official Umm al-Qura calendar, which is
/// fixed in advance. Countries that wait for a moon sighting can differ from
/// it by a day or two, so every conversion takes an `adjustment` in days:
/// 1 makes the Hijri date one day further ahead than the calendar's.
class UmmAlQura {
  UmmAlQura._();

  static const _firstYear = 1445;
  static const lastYear = _firstYear + 55;

  /// 1 Muharram [_firstYear].
  static final _epoch = DateTime.utc(2023, 7, 19);

  /// One entry per year; bit `m - 1` is set when month `m` has 30 days.
  static const _monthLengths = [
    0x92e, 0x26e, 0x55d, 0xada, 0x6d4, 0x6a5, 0xb27, 0xa4d, // 1445
    0x4ad, 0x56d, 0xb5a, 0x754, 0xf49, 0xe92, 0xd26, 0xa56, // 1453
    0x356, 0x6b5, 0xbaa, 0xb92, 0xb25, 0x68b, 0xa9b, 0x55a, // 1461
    0xada, 0x5b4, 0xda9, 0xb52, 0xa9a, 0x536, 0x276, 0x575, // 1469
    0xaf2, 0x6d4, 0x6a9, 0x555, 0x2ad, 0x4bd, 0x9ba, 0x574, // 1477
    0xb69, 0xb52, 0xa95, 0x52d, 0xa5d, 0x4da, 0xad9, 0x6b2, // 1485
    0xe95, 0xe2a, 0xc96, 0x92e, 0xaad, 0x56a, 0xd65, 0xd4a, // 1493
  ];

  static int monthLength(int year, int month) =>
      29 + ((_monthLengths[_clampYear(year) - _firstYear] >> (month - 1)) & 1);

  /// Dates outside the table (before July 2023 or after 2077) return its
  /// nearest end.
  static HijriYmd fromGregorian(DateTime date, {int adjustment = 0}) {
    var days = daysBetween(_epoch, date) + adjustment;
    if (days < 0) return (year: _firstYear, month: 1, day: 1);
    for (var year = _firstYear; year <= lastYear; year++) {
      for (var month = 1; month <= 12; month++) {
        final length = monthLength(year, month);
        if (days < length) return (year: year, month: month, day: days + 1);
        days -= length;
      }
    }
    return (year: lastYear, month: 12, day: monthLength(lastYear, 12));
  }

  /// Local midnight of the Gregorian day that [day]/[month]/[year] falls on.
  static DateTime toGregorian(
    int year,
    int month,
    int day, {
    int adjustment = 0,
  }) {
    final target = _clampYear(year);
    var days = day - 1 - adjustment;
    for (var y = _firstYear; y < target; y++) {
      for (var m = 1; m <= 12; m++) {
        days += monthLength(y, m);
      }
    }
    for (var m = 1; m < month; m++) {
      days += monthLength(target, m);
    }
    return DateTime(_epoch.year, _epoch.month, _epoch.day + days);
  }

  static int _clampYear(int year) => year.clamp(_firstYear, lastYear);
}
