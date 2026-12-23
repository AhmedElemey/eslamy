import 'dart:math';

import '../../../core/utils/calendar_day.dart';
import '../../quran/service/quran_local_source.dart';

/// One reading of the whole mushaf, spread over a number of days.
class Khatma {
  const Khatma({
    required this.id,
    required this.startedOn,
    required this.days,
    required this.pagesDone,
    required this.day,
    required this.pagesBeforeDay,
    this.finishedOn,
  });

  static const int totalPages = QuranText.pageCount;

  final int id;
  final DateTime startedOn;

  /// How many days the user wants to finish in.
  final int days;

  /// Pages read so far, always from page 1 onwards.
  final int pagesDone;

  /// The day [pagesBeforeDay] is about.
  final DateTime day;

  /// [pagesDone] when [day] began. Today's part is counted from here, so it
  /// stays the same while it is being read.
  final int pagesBeforeDay;

  final DateTime? finishedOn;

  bool get isFinished => pagesDone >= totalPages;

  /// This khatma as seen on the day of [now].
  Khatma on(DateTime now) {
    final today = calendarDay(now);
    if (today == day) return this;
    return _copy(day: today, pagesBeforeDay: pagesDone, finishedOn: finishedOn);
  }

  Khatma withPagesDone(int pages) {
    final done = pages.clamp(0, totalPages);
    return _copy(
      pagesDone: done,
      // Correcting the page backwards moves today's part back too.
      pagesBeforeDay: min(pagesBeforeDay, done),
      finishedOn: done == totalPages ? day : null,
    );
  }

  Khatma _copy({
    int? pagesDone,
    DateTime? day,
    int? pagesBeforeDay,
    DateTime? finishedOn,
  }) => Khatma(
    id: id,
    startedOn: startedOn,
    days: days,
    pagesDone: pagesDone ?? this.pagesDone,
    day: day ?? this.day,
    pagesBeforeDay: pagesBeforeDay ?? this.pagesBeforeDay,
    finishedOn: finishedOn,
  );

  /// Days left to read in, today included. Zero or less once the chosen time
  /// has passed.
  int get daysLeft => days - day.difference(startedOn).inDays;

  /// Pages to read today: what was left this morning, spread over the days
  /// left. Past the chosen time it goes on at the original pace.
  int get todayPages {
    final left = totalPages - pagesBeforeDay;
    final pace = daysLeft > 0 ? left / daysLeft : totalPages / days;
    return min(left, pace.ceil());
  }

  int get todayLastPage => pagesBeforeDay + todayPages;

  bool get isTodayDone => pagesDone >= todayLastPage;

  int get nextPage => min(pagesDone + 1, totalPages);

  /// Where reading stops: the end of today's part, or of another part of the
  /// same size for someone reading ahead.
  int get readingLastPage =>
      isTodayDone ? min(pagesDone + todayPages, totalPages) : todayLastPage;
}
