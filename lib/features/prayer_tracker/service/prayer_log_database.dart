import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../../streaks/service/streak_database.dart' show formatDate;
import '../models/prayer_status.dart';

/// Recorded prayers, plus older missed prayers the user only knows a number
/// for (`qada_extra`).
class PrayerLogDatabase {
  static final PrayerLogDatabase _instance = PrayerLogDatabase._internal();
  factory PrayerLogDatabase() => _instance;
  PrayerLogDatabase._internal();

  Future<Database>? _database;

  Future<Database> get database => _database ??= _initDatabase();

  Future<Database> _initDatabase() async {
    return openDatabase(
      join(await getDatabasesPath(), 'prayer_log.db'),
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE prayer_log (
            date TEXT,
            prayer TEXT,
            status TEXT,
            PRIMARY KEY (date, prayer)
          )
        ''');
        await db.execute('''
          CREATE TABLE qada_extra (
            prayer TEXT PRIMARY KEY,
            count INTEGER
          )
        ''');
      },
    );
  }

  /// Every recorded day, keyed by [formatDate].
  Future<Map<String, DayLog>> getLog() async {
    final db = await database;
    final log = <String, DayLog>{};
    for (final row in await db.query('prayer_log')) {
      final status = PrayerStatus.values.asNameMap()[row['status']];
      if (status == null) continue;
      log.putIfAbsent(row['date'] as String, () => {})[row['prayer']
              as String] =
          status;
    }
    return log;
  }

  /// A null [status] removes the record.
  Future<void> setStatus(
    DateTime date,
    String prayer,
    PrayerStatus? status,
  ) async {
    final db = await database;
    if (status == null) {
      await db.delete(
        'prayer_log',
        where: 'date = ? AND prayer = ?',
        whereArgs: [formatDate(date), prayer],
      );
      return;
    }
    await db.insert('prayer_log', {
      'date': formatDate(date),
      'prayer': prayer,
      'status': status.name,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<Map<String, int>> getExtraQada() async {
    final db = await database;
    return {
      for (final row in await db.query('qada_extra'))
        row['prayer'] as String: row['count'] as int,
    };
  }

  Future<void> addExtraQada(Iterable<String> prayers, int count) async {
    final db = await database;
    await db.transaction((txn) async {
      for (final prayer in prayers) {
        await txn.rawInsert(
          'INSERT OR REPLACE INTO qada_extra (prayer, count) VALUES (?, '
          'COALESCE((SELECT count FROM qada_extra WHERE prayer = ?), 0) + ?)',
          [prayer, prayer, count],
        );
      }
    });
  }

  /// Records one missed [prayer] as made up: the oldest one marked on a day
  /// if there is any, else one of the extra count.
  Future<void> makeUpOne(String prayer) async {
    final db = await database;
    await db.transaction((txn) async {
      final marked = await txn.rawUpdate(
        'UPDATE prayer_log SET status = ? WHERE prayer = ? AND date = '
        '(SELECT MIN(date) FROM prayer_log WHERE prayer = ? AND status = ?)',
        [PrayerStatus.madeUp.name, prayer, prayer, PrayerStatus.missed.name],
      );
      if (marked > 0) return;
      await txn.rawUpdate(
        'UPDATE qada_extra SET count = count - 1 '
        'WHERE prayer = ? AND count > 0',
        [prayer],
      );
    });
  }
}
