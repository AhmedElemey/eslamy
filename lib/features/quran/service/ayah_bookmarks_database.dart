import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../models/ayah_bookmark.dart';

/// Ayahs the user bookmarked.
class AyahBookmarksDatabase {
  static final AyahBookmarksDatabase _instance =
      AyahBookmarksDatabase._internal();
  factory AyahBookmarksDatabase() => _instance;
  AyahBookmarksDatabase._internal();

  Future<Database>? _database;

  Future<Database> get database => _database ??= _open();

  Future<Database> _open() async => openDatabase(
    join(await getDatabasesPath(), 'ayah_bookmarks.db'),
    version: 1,
    onCreate:
        (db, version) => db.execute('''
          CREATE TABLE ayah_bookmarks (
            surah INTEGER NOT NULL,
            ayah INTEGER NOT NULL,
            saved_at TEXT NOT NULL,
            PRIMARY KEY (surah, ayah)
          )
        '''),
  );

  /// Newest first.
  Future<List<AyahBookmark>> getAll() async {
    final db = await database;
    final rows = await db.query('ayah_bookmarks', orderBy: 'saved_at DESC');
    return [
      for (final row in rows)
        AyahBookmark(
          surah: row['surah'] as int,
          ayah: row['ayah'] as int,
          savedAt: DateTime.parse(row['saved_at'] as String),
        ),
    ];
  }

  Future<void> add(AyahBookmark bookmark) async {
    final db = await database;
    await db.insert('ayah_bookmarks', {
      'surah': bookmark.surah,
      'ayah': bookmark.ayah,
      'saved_at': bookmark.savedAt.toIso8601String(),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> remove(int surah, int ayah) async {
    final db = await database;
    await db.delete(
      'ayah_bookmarks',
      where: 'surah = ? AND ayah = ?',
      whereArgs: [surah, ayah],
    );
  }
}
