import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

import '../../favorites/service/favorites_database.dart';
import '../../hifz/service/hifz_database.dart';
import '../../khatma/service/khatma_database.dart';
import '../../prayer_tracker/service/prayer_log_database.dart';
import '../../quran/service/ayah_bookmarks_database.dart';
import '../../settings/service/settings_database.dart';
import '../../streaks/service/streak_database.dart';

/// The databases that hold what the person did or chose, by file name. A new
/// one has to be added here to be part of the backup; every table in it is
/// then included. test/features/backup fails for a database that is neither
/// here nor in [databasesNotBackedUp].
final backedUpDatabases = <String, Future<Database> Function()>{
  'ayah_bookmarks.db': () => AyahBookmarksDatabase().database,
  'favorites.db': () => FavoritesDatabase().database,
  'hifz.db': () => HifzDatabase().database,
  'khatma.db': () => KhatmaDatabase().database,
  'prayer_log.db': () => PrayerLogDatabase().database,
  'settings.db': () => SettingsDatabase().database,
  'streaks.db': () => StreakDatabase().database,
};

/// Downloaded or bundled content the app can get again by itself.
const databasesNotBackedUp = {'azkar_cache.db', 'hadith_cache.db'};

/// Keys that belong to this phone or this day, both in SharedPreferences and in
/// settings.db. Every other key is backed up. The location is left out on
/// purpose: the file may be shared, and a new phone finds its own.
const keysNotBackedUp = {
  'prayer_location_lat',
  'prayer_location_lng',
  'mosque_locator_last_result_v1',
  'ayah_of_the_day',
  'quran_overlay_permission_asked',
};

class InvalidBackupException implements Exception {}

/// The file was written by a newer version of the app.
class BackupTooNewException implements Exception {}

typedef _Row = Map<String, Object?>;

/// A backup file that has been read and checked, ready to restore.
class Backup {
  const Backup._(this.createdAt, this._databases, this._preferences);

  static const _format = 'eslamy-backup';
  static const _version = 1;

  final DateTime createdAt;

  /// File name, then table, then rows.
  final Map<String, Map<String, List<_Row>>> _databases;
  final Map<String, Object> _preferences;

  /// Throws [InvalidBackupException] or [BackupTooNewException].
  factory Backup.parse(String content) {
    try {
      final json = jsonDecode(content) as Map<String, dynamic>;
      if (json['format'] != _format) throw InvalidBackupException();
      if ((json['version'] as int) > _version) throw BackupTooNewException();
      return Backup._(
        DateTime.parse(json['createdAt'] as String),
        {
          for (final db in (json['databases'] as Map<String, dynamic>).entries)
            db.key: {
              for (final table in (db.value as Map<String, dynamic>).entries)
                table.key: [
                  for (final row in table.value as List)
                    (row as Map<String, dynamic>).map(
                      (column, value) => MapEntry(column, _cell(value)),
                    ),
                ],
            },
        },
        (json['preferences'] as Map<String, dynamic>).map(
          (key, value) => MapEntry(key, _preference(value)),
        ),
      );
    } on BackupTooNewException {
      rethrow;
    } catch (_) {
      throw InvalidBackupException();
    }
  }

  static Object? _cell(Object? value) =>
      value == null || value is num || value is String
          ? value
          : throw InvalidBackupException();

  static Object _preference(Object? value) => switch (value) {
    bool() || int() || double() || String() => value!,
    List() => value.cast<String>().toList(),
    _ => throw InvalidBackupException(),
  };

  String encode() => jsonEncode({
    'format': _format,
    'version': _version,
    'createdAt': createdAt.toIso8601String(),
    'databases': _databases,
    'preferences': _preferences,
  });
}

class BackupService {
  Future<Backup> create() async {
    final databases = <String, Map<String, List<_Row>>>{};
    for (final entry in backedUpDatabases.entries) {
      final db = await entry.value();
      databases[entry.key] = {
        for (final table in await _tables(db))
          table: [
            for (final row in await db.query(table))
              if (!_isLeftOut(table, row)) row,
          ],
      };
    }
    final prefs = await SharedPreferences.getInstance();
    return Backup._(DateTime.now(), databases, {
      for (final key in _backedUpKeys(prefs)) key: prefs.get(key)!,
    });
  }

  /// Replaces the current data with [backup]. If any part fails, what was
  /// there before is put back and the error is rethrown.
  ///
  /// Anything the file doesn't know about (a table added after it was saved)
  /// keeps its current data, and anything this version doesn't know about is
  /// skipped.
  Future<void> restore(Backup backup) async {
    final before = await create();
    try {
      await _apply(backup);
    } catch (_) {
      await _apply(before);
      rethrow;
    }
  }

  Future<void> _apply(Backup backup) async {
    for (final MapEntry(key: fileName, value: savedTables)
        in backup._databases.entries) {
      final open = backedUpDatabases[fileName];
      if (open == null) continue;
      final db = await open();
      final tables = await _tables(db);
      await db.transaction((txn) async {
        for (final MapEntry(key: table, value: rows) in savedTables.entries) {
          if (!tables.contains(table)) continue;
          final columns = {
            for (final info in await txn.rawQuery(
              'PRAGMA table_info("$table")',
            ))
              info['name'] as String,
          };
          final batch = txn.batch();
          if (table == _settingsTable) {
            batch.delete(
              table,
              where:
                  'key NOT IN (${List.filled(keysNotBackedUp.length, '?').join(', ')})',
              whereArgs: keysNotBackedUp.toList(),
            );
          } else {
            batch.delete(table);
          }
          for (final row in rows) {
            if (_isLeftOut(table, row)) continue;
            batch.insert(table, {
              for (final cell in row.entries)
                if (columns.contains(cell.key)) cell.key: cell.value,
            });
          }
          await batch.commit(noResult: true);
        }
      });
    }

    final prefs = await SharedPreferences.getInstance();
    for (final key in _backedUpKeys(prefs)) {
      if (!backup._preferences.containsKey(key)) await prefs.remove(key);
    }
    for (final MapEntry(:key, :value) in backup._preferences.entries) {
      if (keysNotBackedUp.contains(key)) continue;
      switch (value) {
        case final bool v:
          await prefs.setBool(key, v);
        case final int v:
          await prefs.setInt(key, v);
        case final double v:
          await prefs.setDouble(key, v);
        case final String v:
          await prefs.setString(key, v);
        case final List<String> v:
          await prefs.setStringList(key, v);
      }
    }
  }

  static const _settingsTable = 'app_settings';

  bool _isLeftOut(String table, _Row row) =>
      table == _settingsTable && keysNotBackedUp.contains(row['key']);

  List<String> _backedUpKeys(SharedPreferences prefs) =>
      prefs.getKeys().where((key) => !keysNotBackedUp.contains(key)).toList();

  Future<Set<String>> _tables(Database db) async => {
    for (final row in await db.query(
      'sqlite_master',
      columns: ['name'],
      where:
          "type = 'table' AND name NOT LIKE 'sqlite_%' "
          "AND name != 'android_metadata'",
    ))
      row['name'] as String,
  };
}
