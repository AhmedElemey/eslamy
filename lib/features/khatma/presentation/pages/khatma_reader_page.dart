import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/context_l10n_extension.dart';
import '../../../../core/localization/error_localizer.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/app_background.dart';
import '../../../../shared/widgets/list_error_view.dart';
import '../../../quran/presentation/controllers/ayah_search_providers.dart';
import '../../../quran/presentation/controllers/quran_providers.dart';
import '../../../quran/presentation/pages/quran_verse_detail_page.dart';
import '../../../quran/presentation/widgets/mushaf_view.dart';
import '../../../quran/service/quran_local_source.dart';
import '../controllers/khatma_providers.dart';

/// Reads mushaf pages [fromPage] to [toPage], one per swipe. Moving on from a
/// page counts it as read.
class KhatmaReaderPage extends ConsumerStatefulWidget {
  const KhatmaReaderPage({
    super.key,
    required this.fromPage,
    required this.toPage,
  });

  final int fromPage;
  final int toPage;

  @override
  ConsumerState<KhatmaReaderPage> createState() => _KhatmaReaderPageState();
}

class _KhatmaReaderPageState extends ConsumerState<KhatmaReaderPage> {
  late int _page = widget.fromPage;

  void _onPageChanged(int index) {
    final page = widget.fromPage + index;
    if (page > _page) {
      ref.read(khatmaProvider.notifier).markRead(page - 1);
    }
    setState(() => _page = page);
  }

  Future<void> _finish() async {
    final l10n = context.l10n;
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    await ref.read(khatmaProvider.notifier).markRead(widget.toPage);
    final isWholeQuran = widget.toPage == QuranText.pageCount;
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          isWholeQuran ? l10n.khatmaFinished : l10n.khatmaTodayDone,
        ),
      ),
    );
    navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final textAsync = ref.watch(quranTextProvider);
    // The mini player floats over the bottom of the page.
    final hasPlayer = ref.watch(currentMediaItemProvider).valueOrNull != null;

    return Scaffold(
      backgroundColor: Colors.transparent,
      extendBodyBehindAppBar: true,
      appBar: AppBar(title: Text(l10n.pageNumberLabel(_page))),
      body: AppBackground(
        child: SafeArea(
          child: textAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error:
                (e, _) => ListErrorView(
                  message: localizedError(l10n, e),
                  onRetry: () => ref.invalidate(quranTextProvider),
                ),
            data:
                (text) => PageView.builder(
                  // Pages turn as in a printed mushaf in every language.
                  reverse: Directionality.of(context) == TextDirection.ltr,
                  itemCount: widget.toPage - widget.fromPage + 1,
                  onPageChanged: _onPageChanged,
                  itemBuilder: (_, index) {
                    final page = widget.fromPage + index;
                    return SingleChildScrollView(
                      padding: EdgeInsets.only(bottom: hasPlayer ? 190 : 24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _MushafPage(text: text, page: page),
                          if (page == widget.toPage)
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                              ),
                              child: FilledButton.icon(
                                onPressed: _finish,
                                icon: const Icon(Icons.check_rounded),
                                label: Text(l10n.khatmaFinishPart),
                              ),
                            ),
                        ],
                      ),
                    );
                  },
                ),
          ),
        ),
      ),
    );
  }
}

class _MushafPage extends ConsumerWidget {
  const _MushafPage({required this.text, required this.page});

  final QuranText text;
  final int page;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final parts = text.page(page);
    final withTajweed = ref.watch(tajweedColoringEnabledProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 6, 20, 0),
          child: Text(
            '${parts.first.surah.name} • '
            '${context.l10n.mushafJuzLabel(parts.first.ayahs.first.juz)}',
            style: TextStyle(fontSize: 12, color: AppColors.mutedText(context)),
          ),
        ),
        for (final (:surah, :ayahs) in parts)
          MushafView(
            surahArabicName: surah.name,
            ayahs: ayahs,
            showSurahBanner: ayahs.first.numberInSurah == 1,
            showBasmala:
                ayahs.first.numberInSurah == 1 &&
                QuranText.opensWithBasmala(surah.number),
            tajweedByVerse:
                withTajweed ? _tajweedOf(ref, surah.number) : const {},
            bookmarkedAyahs: ref.watch(surahBookmarksProvider(surah.number)),
            onVerseTap:
                (number, verseText) => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder:
                        (_) => QuranVerseDetailPage(
                          chapterNumber: surah.number,
                          verseNumber: number,
                          verseText: verseText,
                        ),
                  ),
                ),
          ),
      ],
    );
  }

  Map<int, String> _tajweedOf(WidgetRef ref, int surah) {
    final chapter = ref.watch(chapterTajweedProvider(surah)).valueOrNull;
    return {
      for (final verse in chapter?.data.ayahs ?? const [])
        verse.numberInSurah: verse.text,
    };
  }
}
