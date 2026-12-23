import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/context_l10n_extension.dart';
import '../../../../core/localization/display_names.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/arabic_numerals.dart';
import '../../../../shared/widgets/app_background.dart';
import '../../../../shared/widgets/glass_card.dart';
import '../../../quran/presentation/controllers/quran_providers.dart';
import '../../../quran/service/quran_local_source.dart';
import '../../models/hifz_review.dart';
import '../controllers/hifz_providers.dart';

/// The memorized parts to recite today.
class HifzReviewPage extends ConsumerWidget {
  const HifzReviewPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final hifz = ref.watch(hifzProvider);
    final text = ref.watch(quranTextProvider).valueOrNull;
    final due = hifz.dueReviews(DateTime.now());

    return Scaffold(
      backgroundColor: Colors.transparent,
      extendBodyBehindAppBar: true,
      appBar: AppBar(title: Text(l10n.hifzReviewTitle)),
      body: AppBackground(
        child: SafeArea(
          child:
              text == null
                  ? const Center(child: CircularProgressIndicator())
                  : due.isEmpty
                  ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        l10n.hifzReviewNone,
                        textAlign: TextAlign.center,
                      ),
                    ),
                  )
                  : ListView(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    children: [
                      Text(
                        l10n.hifzReviewHelp,
                        style: TextStyle(color: AppColors.mutedText(context)),
                      ),
                      const SizedBox(height: 12),
                      for (final review in due)
                        Padding(
                          key: ValueKey((review.surah, review.page)),
                          padding: const EdgeInsets.only(bottom: 12),
                          child: _ReviewCard(
                            review: review,
                            text: text,
                            memorized: hifz.ayahsOf(review.surah),
                          ),
                        ),
                    ],
                  ),
        ),
      ),
    );
  }
}

class _ReviewCard extends ConsumerStatefulWidget {
  const _ReviewCard({
    required this.review,
    required this.text,
    required this.memorized,
  });

  final HifzReview review;
  final QuranText text;
  final Set<int> memorized;

  @override
  ConsumerState<_ReviewCard> createState() => _ReviewCardState();
}

class _ReviewCardState extends ConsumerState<_ReviewCard> {
  bool _showText = false;
  bool _saving = false;

  Future<void> _answer(bool remembered) async {
    setState(() => _saving = true);
    try {
      await ref
          .read(hifzProvider.notifier)
          .review(widget.review, remembered: remembered);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final review = widget.review;
    final surah = widget.text.surah(review.surah);
    final ayahs = [
      for (final ayah in widget.text.ayahsOf(review.surah))
        if (ayah.page == review.page &&
            widget.memorized.contains(ayah.numberInSurah))
          ayah,
    ];
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            localizedChapterName(
              context: context,
              arabicName: surah.name,
              englishName: surah.englishName,
            ),
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 2),
          Text(
            l10n.hifzReviewAyahs(
              formatAyahRanges([
                for (final ayah in ayahs) ayah.numberInSurah,
              ], separator: isArabicLocale(context) ? '، ' : ', '),
              review.page,
            ),
            style: TextStyle(color: AppColors.mutedText(context)),
          ),
          if (_showText) ...[
            const SizedBox(height: 12),
            Text(
              [
                for (final ayah in ayahs)
                  '${ayah.text} ۝${toArabicIndicDigits(ayah.numberInSurah)}',
              ].join(' '),
              textDirection: TextDirection.rtl,
              textAlign: TextAlign.justify,
              style: AppTypography.ayah(context, size: 22),
            ),
          ],
          const SizedBox(height: 4),
          TextButton.icon(
            onPressed: () => setState(() => _showText = !_showText),
            icon: Icon(
              _showText
                  ? Icons.visibility_off_outlined
                  : Icons.visibility_outlined,
            ),
            label: Text(_showText ? l10n.hifzHideText : l10n.hifzShowText),
          ),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: _saving ? null : () => _answer(false),
                  child: Text(l10n.hifzForgot),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  onPressed: _saving ? null : () => _answer(true),
                  child: Text(l10n.hifzRemembered),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
