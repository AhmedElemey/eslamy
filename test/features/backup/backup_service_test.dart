import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:eslamy/features/backup/service/backup_service.dart';
import 'package:eslamy/features/favorites/models/favorite_surah.dart';
import 'package:eslamy/features/favorites/service/favorites_database.dart';
import 'package:eslamy/features/hifz/service/hifz_database.dart';
import 'package:eslamy/features/settings/service/settings_database.dart';

import '../../support/sqflite_ffi_setup.dart';

void main() {
  final service = BackupService();

  setUpAll(() async {
    initSqfliteFfiForTests();
    // A folder of its own: other test files use the same database names.
    final dir = await Directory.systemTemp.createTemp('eslamy_backup_test');
    await databaseFactory.setDatabasesPath(dir.path);
  });

  FavoriteSurah surah(int number) => FavoriteSurah(
    chapterNumber: number,
    chapterName: 'سورة',
    chapterEnglishName: 'Surah',
    savedAt: DateTime(2026, 12, 1),
  );

  Future<Set<int>> favorites() async =>
      (await FavoritesDatabase().getAllQuranFavorites())
          .map((f) => f.chapterNumber)
          .toSet();

  setUp(() async {
    SharedPreferences.setMockInitialValues({
      'an_int': 33,
      'a_double': 1.0,
      'a_bool': true,
      'a_string': 'سبحان الله',
      'a_list': ['a', 'b'],
      'prayer_location_lat': 30.04,
    });
    await FavoritesDatabase().deleteAllQuranFavorites();
    await FavoritesDatabase().insertQuranFavorite(surah(18));
    await HifzDatabase().unmarkMemorized(2);
    await HifzDatabase().markMemorized(112);
    await SettingsDatabase().setValue('theme_mode', 'dark');
    await SettingsDatabase().setValue('prayer_location_lat', '30.04');
  });

  test('brings everything back through the file, and only that', () async {
    final file = (await service.create()).encode();

    await FavoritesDatabase().deleteAllQuranFavorites();
    await FavoritesDatabase().insertQuranFavorite(surah(36));
    await HifzDatabase().unmarkMemorized(112);
    await HifzDatabase().markMemorized(2);
    await SettingsDatabase().setValue('theme_mode', 'light');
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('a_list');
    await prefs.setInt('an_int', 1);
    await prefs.setInt('added_later', 1);
    await prefs.setDouble('prayer_location_lat', 41.9);
    await SettingsDatabase().setValue('prayer_location_lat', '41.9');

    await service.restore(Backup.parse(file));

    expect(await favorites(), {18});
    expect(await HifzDatabase().getMemorizedSurahs(), {112});
    expect(await SettingsDatabase().getValue('theme_mode'), 'dark');
    expect(prefs.getInt('an_int'), 33);
    expect(prefs.getDouble('a_double'), 1.0);
    expect(prefs.getBool('a_bool'), isTrue);
    expect(prefs.getString('a_string'), 'سبحان الله');
    expect(prefs.getStringList('a_list'), ['a', 'b']);
    expect(prefs.containsKey('added_later'), isFalse);
    // This phone's location is neither saved nor replaced.
    expect(file, isNot(contains('prayer_location')));
    expect(prefs.getDouble('prayer_location_lat'), 41.9);
    expect(await SettingsDatabase().getValue('prayer_location_lat'), '41.9');
  });

  test('skips databases, tables and columns this version lacks', () async {
    final json =
        jsonDecode((await service.create()).encode()) as Map<String, dynamic>;
    final databases = json['databases'] as Map<String, dynamic>;
    databases['future.db'] = {
      'things': [
        {'id': 1},
      ],
    };
    (databases['hifz.db'] as Map)['future_table'] = [
      {'id': 1},
    ];
    ((databases['hifz.db'] as Map)['hifz_progress'] as List)
            .cast<Map<String, dynamic>>()
            .first['future_column'] =
        1;

    await service.restore(Backup.parse(jsonEncode(json)));

    expect(await HifzDatabase().getMemorizedSurahs(), {112});
  });

  test('a restore that fails half way leaves the data as it was', () async {
    final json =
        jsonDecode((await service.create()).encode()) as Map<String, dynamic>;
    final databases = json['databases'] as Map<String, dynamic>;
    (databases['favorites.db'] as Map)['quran_favorites'] = <Object>[];
    // surah_number is there, the required memorized_at is not.
    (databases['hifz.db'] as Map)['hifz_progress'] = [
      {'surah_number': 5},
    ];

    await expectLater(
      service.restore(Backup.parse(jsonEncode(json))),
      throwsA(anything),
    );

    expect(await favorites(), {18});
    expect(await HifzDatabase().getMemorizedSurahs(), {112});
  });

  test('rejects files that are not a usable backup', () {
    for (final content in [
      '',
      'hello',
      '[]',
      '{}',
      '{"format":"eslamy-backup","version":1}',
    ]) {
      expect(
        () => Backup.parse(content),
        throwsA(isA<InvalidBackupException>()),
        reason: content,
      );
    }
    expect(
      () => Backup.parse('{"format":"eslamy-backup","version":2}'),
      throwsA(isA<BackupTooNewException>()),
    );
  });

  test('every database in the app is backed up or left out on purpose', () {
    final names = {
      for (final file in Directory('lib').listSync(recursive: true))
        if (file is File && file.path.endsWith('.dart'))
          for (final match in RegExp(
            r'''['"/](\w+\.db)['"]''',
          ).allMatches(file.readAsStringSync()))
            match[1]!,
    };
    expect(names, {...backedUpDatabases.keys, ...databasesNotBackedUp});
  });
}
