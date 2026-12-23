import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../../../core/utils/calendar_day.dart';
import '../models/khatma.dart';

/// The khatma being read and the ones already completed.
class KhatmaDatabase {
  static final KhatmaDatabase _instance = KhatmaDatabase._internal();
  factory KhatmaDatabase() => _instance;
  KhatmaDatabase._internal();

  Future<Database>? _database;

  Future<Database> get database => _database ??= _open();

  Future<Database> _open() async => openDatabase(
    join(await getDatabasesPath(), 'khatma.db'),
    version: 1,
    onCreate:
        (db, version) => db.execute('''
          CREATE TABLE khatmas (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            started_on TEXT NOT NULL,
            days INTEGER NOT NULL,
            pages_done INTEGER NOT NULL,
            day TEXT NOT NULL,
            pages_before_day INTEGER NOT NULL,
            finished_on TEXT
          )
        '''),
  );

  /// The latest khatma, finished or not.
  Future<Khatma?> getLatest() async {
    final db = await database;
    final rows = await db.query('khatmas', orderBy: 'id DESC', limit: 1);
    if (rows.isEmpty) return null;
    final row = rows.first;
    final finishedOn = row['finished_on'] as String?;
    return Khatma(
      id: row['id'] as int,
      startedOn: decodeDay(row['started_on'] as String),
      days: row['days'] as int,
      pagesDone: row['pages_done'] as int,
      day: decodeDay(row['day'] as String),
      pagesBeforeDay: row['pages_before_day'] as int,
      finishedOn: finishedOn == null ? null : decodeDay(finishedOn),
    );
  }

  Future<int> countFinished() async {
    final db = await database;
    final rows = await db.rawQuery(
      'SELECT COUNT(*) FROM khatmas WHERE finished_on IS NOT NULL',
    );
    return Sqflite.firstIntValue(rows) ?? 0;
  }

  Future<Khatma> start({required int days, required DateTime now}) async {
    final db = await database;
    final today = calendarDay(now);
    final id = await db.insert('khatmas', {
      'started_on': encodeDay(today),
      'days': days,
      'pages_done': 0,
      'day': encodeDay(today),
      'pages_before_day': 0,
    });
    return Khatma(
      id: id,
      startedOn: today,
      days: days,
      pagesDone: 0,
      day: today,
      pagesBeforeDay: 0,
    );
  }

  Future<void> save(Khatma khatma) async {
    final db = await database;
    final finishedOn = khatma.finishedOn;
    await db.update(
      'khatmas',
      {
        'pages_done': khatma.pagesDone,
        'day': encodeDay(khatma.day),
        'pages_before_day': khatma.pagesBeforeDay,
        'finished_on': finishedOn == null ? null : encodeDay(finishedOn),
      },
      where: 'id = ?',
      whereArgs: [khatma.id],
    );
  }

  Future<void> delete(int id) async {
    final db = await database;
    await db.delete('khatmas', where: 'id = ?', whereArgs: [id]);
  }
}
