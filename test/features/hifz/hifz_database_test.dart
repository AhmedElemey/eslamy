import 'package:eslamy/core/utils/calendar_day.dart';
import 'package:eslamy/features/hifz/models/hifz_review.dart';
import 'package:eslamy/features/hifz/presentation/controllers/hifz_providers.dart';
import 'package:eslamy/features/hifz/service/hifz_database.dart';
import 'package:eslamy/features/quran/service/quran_local_source.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../../support/sqflite_ffi_setup.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final db = HifzDatabase();
  final today = calendarDay(DateTime.now());
  DateTime inDays(int n) => today.add(Duration(days: n));

  HifzController controller() {
    final c = HifzController(db, QuranLocalSource.instance.text);
    addTearDown(c.dispose);
    return c;
  }

  setUpAll(() async {
    initSqfliteFfiForTests();
    // Starts from a version 1 file, as people who already use the app have.
    final path = join(await getDatabasesPath(), 'hifz.db');
    await deleteDatabase(path);
    final old = await openDatabase(
      path,
      version: 1,
      onCreate:
          (db, _) => db.execute(
            'CREATE TABLE hifz_progress '
            '(surah_number INTEGER PRIMARY KEY, memorized_at TEXT NOT NULL)',
          ),
    );
    for (final surah in [1, 112]) {
      await old.insert('hifz_progress', {
        'surah_number': surah,
        'memorized_at': '2026-01-01T00:00:00.000',
      });
    }
    await old.close();
  });

  test('surahs marked before this version become memorized ayahs', () async {
    final c = controller();
    await c.loaded;
    expect(c.state.ayahsOf(1), {1, 2, 3, 4, 5, 6, 7});
    expect(c.state.ayahsOf(112), {1, 2, 3, 4});
    expect(c.state.ayahCount, 11);
    expect(c.state.reviews, hasLength(2));
    expect(await db.getWholeSurahs(), isEmpty);

    final again = controller();
    await again.loaded;
    expect(again.state.ayahCount, 11);
  });

  group('marking ayahs', () {
    setUp(() async {
      final c = controller();
      await c.loaded;
      for (final surah in c.state.ayahs.keys.toList()) {
        await c.setAyahs(surah, const {});
      }
      expect(c.state.reviews, isEmpty);
    });

    test('schedules one review per page, from tomorrow', () async {
      final c = controller();
      // Al-Baqara 1-5 are on page 2, and 6 on page 3.
      await c.setAyahs(2, {1, 2, 3, 6});
      expect(c.state.reviews.map((r) => (r.page, r.dueOn)), [
        (2, inDays(1)),
        (3, inDays(1)),
      ]);
      expect(c.state.dueReviews(DateTime.now()), isEmpty);
      expect(c.state.nextReviewDay(DateTime.now()), inDays(1));
    });

    test('quick taps one after the other are all kept', () async {
      final c = controller();
      await Future.wait([
        c.setAyahs(2, {1}),
        c.setAyahs(2, {1, 2}),
        c.setAyahs(3, {1}),
      ]);
      expect(c.state.ayahsOf(2), {1, 2});
      expect(c.state.ayahsOf(3), {1});
    });

    test('a page loses its review with its last ayah', () async {
      final c = controller();
      await c.setAyahs(2, {5, 6});
      await c.setAyahs(2, {5});
      expect(c.state.reviews.map((r) => r.page), [2]);
    });

    test('reviewing well pushes the next one further away', () async {
      final c = controller();
      await c.setAyahs(1, {1});
      await c.review(c.state.reviews.single, remembered: true);
      expect(c.state.reviews.single.dueOn, inDays(3));
      await c.review(c.state.reviews.single, remembered: true);
      expect(c.state.reviews.single.dueOn, inDays(7));
      await c.review(c.state.reviews.single, remembered: false);
      expect(c.state.reviews.single.dueOn, inDays(1));
    });

    test('a long surah does not come up for review all at once', () async {
      final c = controller();
      await c.setAyahs(2, {for (var i = 1; i <= 286; i++) i});
      final perDay = <DateTime, int>{};
      for (final review in c.state.reviews) {
        perDay[review.dueOn] = (perDay[review.dueOn] ?? 0) + 1;
      }
      expect(c.state.reviews, hasLength(48));
      expect(perDay.values.every((n) => n <= 5), isTrue);
    });
  });

  test('ranges are written compactly', () {
    expect(
      formatAyahRanges([1, 2, 3, 5, 8, 9], separator: ', '),
      '1–3, 5, 8–9',
    );
    expect(formatAyahRanges([4]), '4');
  });
}
