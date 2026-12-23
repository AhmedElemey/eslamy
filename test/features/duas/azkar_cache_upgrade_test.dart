import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:eslamy/features/duas/data/azkar_cache_database.dart';

import '../../support/sqflite_ffi_setup.dart';

void main() {
  setUpAll(() async {
    initSqfliteFfiForTests();
    final dir = await Directory.systemTemp.createTemp('eslamy_azkar_upgrade');
    await databaseFactory.setDatabasesPath(dir.path);
  });

  test('a cache from an older version is emptied so it seeds again', () async {
    final old = await openDatabase(
      join(await getDatabasesPath(), 'azkar_cache.db'),
      version: 1,
      onCreate: (db, _) async {
        await db.execute(
          'CREATE TABLE azkar_categories '
          '(id TEXT PRIMARY KEY, name TEXT NOT NULL, description TEXT)',
        );
        await db.execute(
          'CREATE TABLE azkar_items (id INTEGER PRIMARY KEY, '
          'category_id TEXT NOT NULL, title TEXT, arabic TEXT NOT NULL, '
          'transliteration TEXT, translation TEXT, source TEXT, '
          'repeat_count INTEGER)',
        );
        await db.insert('azkar_categories', {'id': 'morning', 'name': 'M'});
        await db.insert('azkar_items', {
          'id': 1,
          'category_id': 'morning',
          'arabic': 'x',
        });
      },
    );
    await old.close();

    expect(await AzkarCacheDatabase().isEmpty(), isTrue);
    expect(await AzkarCacheDatabase().getCategories(), isEmpty);
  });
}
