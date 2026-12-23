import 'package:eslamy/features/quran/presentation/controllers/ayah_search_providers.dart';
import 'package:eslamy/features/quran/service/ayah_bookmarks_database.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/sqflite_ffi_setup.dart';

void main() {
  setUpAll(initSqfliteFfiForTests);

  test('bookmarks are kept, newest first, and can be removed', () async {
    final db = AyahBookmarksDatabase();
    for (final b in await db.getAll()) {
      await db.remove(b.surah, b.ayah);
    }
    final notifier = AyahBookmarksNotifier(db);
    addTearDown(notifier.dispose);

    expect(await notifier.toggle(2, 255), isTrue);
    expect(await notifier.toggle(18, 10), isTrue);
    expect((await db.getAll()).map((b) => (b.surah, b.ayah)), [
      (18, 10),
      (2, 255),
    ]);

    expect(await notifier.toggle(2, 255), isFalse);
    expect((await db.getAll()).map((b) => (b.surah, b.ayah)), [(18, 10)]);
  });
}
