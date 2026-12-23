import 'package:eslamy/core/utils/calendar_day.dart';
import 'package:eslamy/features/khatma/models/khatma.dart';
import 'package:eslamy/features/khatma/service/khatma_database.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/sqflite_ffi_setup.dart';

void main() {
  final start = DateTime(2026, 12, 1, 21);
  DateTime dayN(int n) => DateTime(2026, 12, n, 9);

  Khatma khatma({int days = 30}) => Khatma(
    id: 1,
    startedOn: calendarDay(start),
    days: days,
    pagesDone: 0,
    day: calendarDay(start),
    pagesBeforeDay: 0,
  );

  test('reading each day\'s part finishes exactly on time', () {
    for (final days in [1, 7, 15, 30, 60, 604]) {
      var k = khatma(days: days);
      for (var d = 0; d < days; d++) {
        k = k.on(start.add(Duration(days: d)));
        expect(k.isFinished, isFalse, reason: '$days days, day $d');
        k = k.withPagesDone(k.todayLastPage);
        expect(k.isTodayDone, isTrue);
      }
      expect(k.pagesDone, Khatma.totalPages, reason: '$days days');
      expect(k.finishedOn, isNotNull);
    }
  });

  test('today\'s part stays the same while it is read', () {
    var k = khatma();
    expect((k.nextPage, k.todayLastPage), (1, 21));
    k = k.withPagesDone(10);
    expect((k.nextPage, k.todayLastPage, k.todayPages), (11, 21, 21));
    expect(k.isTodayDone, isFalse);
  });

  test('missed days are spread over the days left', () {
    final k = khatma().on(dayN(16));
    expect(k.daysLeft, 15);
    expect(k.todayPages, (604 / 15).ceil());
  });

  test('past the chosen time it goes on at the original pace', () {
    final k = khatma().withPagesDone(300).on(DateTime(2027, 2, 1));
    expect(k.daysLeft, lessThanOrEqualTo(0));
    expect(k.todayPages, 21);
  });

  test('reading ahead offers another part, up to the last page', () {
    final k = khatma().withPagesDone(21);
    expect((k.nextPage, k.readingLastPage), (22, 42));
    expect(khatma(days: 1).withPagesDone(604).readingLastPage, 604);
  });

  test('going back a page moves today\'s part back too', () {
    final k = khatma().withPagesDone(40).on(dayN(2)).withPagesDone(5);
    expect(k.nextPage, 6);
    expect(k.isTodayDone, isFalse);
  });

  test('a finished khatma is still finished the next day', () {
    final k = khatma().withPagesDone(604).on(dayN(5));
    expect(k.isFinished, isTrue);
    expect(k.finishedOn, isNotNull);
  });

  group('KhatmaDatabase', () {
    setUpAll(initSqfliteFfiForTests);
    final db = KhatmaDatabase();

    setUp(() async {
      for (var k = await db.getLatest(); k != null; k = await db.getLatest()) {
        await db.delete(k.id);
      }
    });

    test('keeps progress and counts finished khatmas', () async {
      expect(await db.getLatest(), isNull);
      final started = await db.start(days: 30, now: start);
      await db.save(started.on(dayN(3)).withPagesDone(50));

      final saved = (await db.getLatest())!;
      expect(saved.pagesDone, 50);
      expect(saved.startedOn, calendarDay(start));
      expect(saved.day, calendarDay(dayN(3)));
      expect(await db.countFinished(), 0);

      await db.save(saved.withPagesDone(604));
      expect(await db.countFinished(), 1);
      await db.start(days: 7, now: dayN(20));
      expect((await db.getLatest())!.pagesDone, 0);
      expect(await db.countFinished(), 1);
    });
  });
}
