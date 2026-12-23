import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../../../core/utils/calendar_day.dart';
import '../models/hifz_review.dart';

/// Which ayahs the user has memorized, and when to review them.
class HifzDatabase {
  static final HifzDatabase _instance = HifzDatabase._internal();
  factory HifzDatabase() => _instance;
  HifzDatabase._internal();

  Future<Database>? _database;

  Future<Database> get database => _database ??= _open();

  Future<Database> _open() async => openDatabase(
    join(await getDatabasesPath(), 'hifz.db'),
    version: 2,
    onCreate: (db, version) async {
      await _createSurahTable(db);
      await _createAyahTables(db);
    },
    onUpgrade: (db, from, to) => _createAyahTables(db),
  );

  /// Whole surahs, as version 1 stored them. Turned into ayahs when hifz is
  /// loaded (see HifzController), and empty from then on.
  static Future<void> _createSurahTable(Database db) => db.execute('''
    CREATE TABLE hifz_progress (
      surah_number INTEGER PRIMARY KEY,
      memorized_at TEXT NOT NULL
    )
  ''');

  static Future<void> _createAyahTables(Database db) async {
    await db.execute('''
      CREATE TABLE hifz_ayahs (
        surah INTEGER NOT NULL,
        ayah INTEGER NOT NULL,
        memorized_at TEXT NOT NULL,
        PRIMARY KEY (surah, ayah)
      )
    ''');
    await db.execute('''
      CREATE TABLE hifz_reviews (
        surah INTEGER NOT NULL,
        page INTEGER NOT NULL,
        step INTEGER NOT NULL,
        due_on TEXT NOT NULL,
        PRIMARY KEY (surah, page)
      )
    ''');
  }

  Future<List<int>> getWholeSurahs() async {
    final db = await database;
    final rows = await db.query('hifz_progress', orderBy: 'surah_number');
    return [for (final row in rows) row['surah_number'] as int];
  }

  Future<Map<int, Set<int>>> getAyahs() async {
    final db = await database;
    final result = <int, Set<int>>{};
    for (final row in await db.query('hifz_ayahs', orderBy: 'surah, ayah')) {
      (result[row['surah'] as int] ??= {}).add(row['ayah'] as int);
    }
    return result;
  }

  Future<List<HifzReview>> getReviews() async {
    final db = await database;
    final rows = await db.query('hifz_reviews', orderBy: 'due_on, surah, page');
    return [
      for (final row in rows)
        HifzReview(
          surah: row['surah'] as int,
          page: row['page'] as int,
          step: row['step'] as int,
          dueOn: decodeDay(row['due_on'] as String),
        ),
    ];
  }

  /// Applies one change to a surah, all of it or none.
  Future<void> updateSurah(
    int surah, {
    Iterable<int> addAyahs = const [],
    Iterable<int> removeAyahs = const [],
    Iterable<HifzReview> reviews = const [],
    Iterable<int> removeReviewPages = const [],
  }) async {
    final db = await database;
    final now = DateTime.now().toIso8601String();
    await db.transaction((txn) async {
      final batch = txn.batch();
      for (final ayah in addAyahs) {
        batch.insert('hifz_ayahs', {
          'surah': surah,
          'ayah': ayah,
          'memorized_at': now,
        }, conflictAlgorithm: ConflictAlgorithm.ignore);
      }
      for (final ayah in removeAyahs) {
        batch.delete(
          'hifz_ayahs',
          where: 'surah = ? AND ayah = ?',
          whereArgs: [surah, ayah],
        );
      }
      for (final page in removeReviewPages) {
        batch.delete(
          'hifz_reviews',
          where: 'surah = ? AND page = ?',
          whereArgs: [surah, page],
        );
      }
      for (final review in reviews) {
        batch.insert(
          'hifz_reviews',
          _reviewRow(review),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      batch.delete(
        'hifz_progress',
        where: 'surah_number = ?',
        whereArgs: [surah],
      );
      await batch.commit(noResult: true);
    });
  }

  Future<void> saveReview(HifzReview review) async {
    final db = await database;
    await db.insert(
      'hifz_reviews',
      _reviewRow(review),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  static Map<String, Object> _reviewRow(HifzReview review) => {
    'surah': review.surah,
    'page': review.page,
    'step': review.step,
    'due_on': encodeDay(review.dueOn),
  };
}
