import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../quran/models/quran_models.dart';
import '../../../quran/service/quran_local_source.dart';
import '../../models/hifz_review.dart';
import '../../service/hifz_database.dart';

class HifzState {
  const HifzState({this.ayahs = const {}, this.reviews = const []});

  /// Memorized ayah numbers of each surah.
  final Map<int, Set<int>> ayahs;
  final List<HifzReview> reviews;

  int get ayahCount => ayahs.values.fold(0, (sum, set) => sum + set.length);

  Set<int> ayahsOf(int surah) => ayahs[surah] ?? const {};

  List<HifzReview> dueReviews(DateTime now) =>
      reviews.where((r) => r.isDue(now)).toList();

  /// The day of the next review that isn't due yet.
  DateTime? nextReviewDay(DateTime now) {
    DateTime? next;
    for (final review in reviews) {
      if (review.isDue(now)) continue;
      if (next == null || review.dueOn.isBefore(next)) next = review.dueOn;
    }
    return next;
  }
}

final hifzDatabaseProvider = Provider((ref) => HifzDatabase());

/// Not autoDispose: the home screen reads this alongside the Hifz pages.
final hifzProvider = StateNotifierProvider<HifzController, HifzState>((ref) {
  return HifzController(
    ref.watch(hifzDatabaseProvider),
    QuranLocalSource.instance.text,
  );
});

class HifzController extends StateNotifier<HifzState> {
  HifzController(this._db, this._quranText) : super(const HifzState()) {
    loaded = _load();
  }

  final HifzDatabase _db;
  final Future<QuranText> Function() _quranText;

  /// Completes once the saved progress is in [state].
  late final Future<void> loaded;

  /// Changes run one after the other, as each builds on the state before it.
  Future<void> _queue = Future.value();

  Future<void> _load() async {
    await _refresh();
    final wholeSurahs = await _db.getWholeSurahs();
    if (wholeSurahs.isEmpty) return;
    final text = await _quranText();
    for (final surah in wholeSurahs) {
      await _apply(surah, {
        for (var i = 1; i <= text.surah(surah).numberOfAyahs; i++) i,
      });
    }
  }

  Future<void> _refresh() async {
    final ayahs = await _db.getAyahs();
    final reviews = await _db.getReviews();
    if (mounted) state = HifzState(ayahs: ayahs, reviews: reviews);
  }

  /// Makes [ayahs] the memorized ayahs of [surah].
  Future<void> setAyahs(int surah, Set<int> ayahs) =>
      _change(() => _apply(surah, ayahs));

  Future<void> review(HifzReview review, {required bool remembered}) =>
      _change(() async {
        await _db.saveReview(
          review.reviewed(remembered: remembered, now: DateTime.now()),
        );
        await _refresh();
      });

  Future<void> _change(Future<void> Function() action) {
    final result = _queue.then((_) => loaded).then((_) => action());
    _queue = result.catchError((_) {});
    return result;
  }

  Future<void> _apply(int surah, Set<int> ayahs) async {
    final text = await _quranText();
    final before = state.ayahsOf(surah);
    final added = ayahs.difference(before);
    final removed = before.difference(ayahs);
    final pagesOf = {
      for (final QuranVerse verse in text.ayahsOf(surah))
        verse.numberInSurah: verse.page,
    };
    // A page with new ayahs on it is reviewed soon again. A page with no
    // ayahs left has nothing to review.
    final startPages = {for (final ayah in added) pagesOf[ayah]!};
    final keptPages = {for (final ayah in ayahs) pagesOf[ayah]!};
    final emptyPages = {
      for (final ayah in removed) pagesOf[ayah]!,
    }.difference(keptPages);
    await _db.updateSurah(
      surah,
      addAyahs: added,
      removeAyahs: removed,
      removeReviewPages: emptyPages,
      reviews: scheduleFirstReviews(
        surah: surah,
        pages: startPages,
        existing: state.reviews.where(
          (r) => r.surah != surah || !startPages.contains(r.page),
        ),
        now: DateTime.now(),
      ),
    );
    await _refresh();
  }
}
