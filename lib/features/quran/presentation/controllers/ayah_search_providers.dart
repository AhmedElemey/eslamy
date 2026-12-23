import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/ayah_bookmark.dart';
import '../../models/quran_models.dart';
import '../../service/ayah_bookmarks_database.dart';
import '../../service/quran_local_source.dart';
import '../../service/quran_search.dart';
import 'quran_providers.dart';

final quranSearchIndexProvider = FutureProvider<QuranSearchIndex>(
  (ref) async => compute(
    QuranSearchIndex.new,
    await QuranLocalSource.instance.searchTexts(),
  ),
);

/// Ayahs matching the words, or the "2:255" reference, in the query.
final ayahSearchProvider = FutureProvider.autoDispose
    .family<List<AyahWithSurah>, String>((ref, query) async {
      final text = await ref.watch(quranTextProvider.future);
      final reference = parseAyahReference(query, text);
      if (reference != null) return [text.ayahAt(reference)];
      final index = await ref.watch(quranSearchIndexProvider.future);
      return [for (final i in index.search(query)) text.ayahAt(i)];
    });

final ayahBookmarksProvider =
    StateNotifierProvider<AyahBookmarksNotifier, List<AyahBookmark>>(
      (ref) => AyahBookmarksNotifier(AyahBookmarksDatabase()),
    );

/// Bookmarked ayah numbers of one surah.
final surahBookmarksProvider = Provider.family<Set<int>, int>(
  (ref, surah) => {
    for (final bookmark in ref.watch(ayahBookmarksProvider))
      if (bookmark.surah == surah) bookmark.ayah,
  },
);

class AyahBookmarksNotifier extends StateNotifier<List<AyahBookmark>> {
  AyahBookmarksNotifier(this._db) : super(const []) {
    _loaded = _load();
  }

  final AyahBookmarksDatabase _db;
  late final Future<void> _loaded;

  Future<void> _load() async {
    final saved = await _db.getAll();
    if (mounted) state = saved;
  }

  /// Returns whether the ayah is bookmarked now.
  Future<bool> toggle(int surah, int ayah) async {
    await _loaded;
    bool isThis(AyahBookmark b) => b.surah == surah && b.ayah == ayah;
    if (state.any(isThis)) {
      state = state.where((b) => !isThis(b)).toList();
      await _db.remove(surah, ayah);
      return false;
    }
    final bookmark = AyahBookmark(
      surah: surah,
      ayah: ayah,
      savedAt: DateTime.now(),
    );
    state = [bookmark, ...state];
    await _db.add(bookmark);
    return true;
  }
}
