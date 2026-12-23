import 'dart:math';

import '../../../core/utils/calendar_day.dart';

/// When to recite the memorized ayahs of one surah on one mushaf page again.
///
/// A page is short enough to recite in one go and long enough that a surah
/// doesn't turn into hundreds of separate reviews.
class HifzReview {
  const HifzReview({
    required this.surah,
    required this.page,
    required this.step,
    required this.dueOn,
  });

  /// Days until the next review, growing each time it is recited well.
  static const List<int> intervals = [1, 3, 7, 14, 30, 60, 90];

  final int surah;
  final int page;
  final int step;
  final DateTime dueOn;

  bool isDue(DateTime now) => !dueOn.isAfter(calendarDay(now));

  HifzReview reviewed({required bool remembered, required DateTime now}) {
    final next = remembered ? min(step + 1, intervals.length - 1) : 0;
    return HifzReview(
      surah: surah,
      page: page,
      step: next,
      dueOn: calendarDay(now).add(Duration(days: intervals[next])),
    );
  }
}

/// First reviews for newly memorized pages, starting tomorrow. Someone who
/// marks many surahs at once gets a few pages a day, not all of them at once.
List<HifzReview> scheduleFirstReviews({
  required int surah,
  required Iterable<int> pages,
  required Iterable<HifzReview> existing,
  required DateTime now,
}) {
  final perDay = max(5, ((existing.length + pages.length) / 30).ceil());
  final load = <DateTime, int>{};
  for (final review in existing) {
    load[review.dueOn] = (load[review.dueOn] ?? 0) + 1;
  }
  final result = <HifzReview>[];
  var day = calendarDay(now).add(const Duration(days: 1));
  for (final page in pages) {
    while ((load[day] ?? 0) >= perDay) {
      day = day.add(const Duration(days: 1));
    }
    load[day] = (load[day] ?? 0) + 1;
    result.add(HifzReview(surah: surah, page: page, step: 0, dueOn: day));
  }
  return result;
}

/// Writes ayah numbers compactly, e.g. `1–5، 8` for 1, 2, 3, 4, 5 and 8.
String formatAyahRanges(List<int> ayahs, {String separator = '، '}) {
  final parts = <String>[];
  for (var i = 0; i < ayahs.length; i++) {
    final from = ayahs[i];
    while (i + 1 < ayahs.length && ayahs[i + 1] == ayahs[i] + 1) {
      i++;
    }
    parts.add(from == ayahs[i] ? '$from' : '$from–${ayahs[i]}');
  }
  return parts.join(separator);
}
