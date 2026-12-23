import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/context_l10n_extension.dart';
import '../../../../core/localization/display_names.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/glass_card.dart';
import '../../../quran/data/surah_names.dart';
import '../../../quran/presentation/controllers/quran_providers.dart';
import '../../../quran/presentation/widgets/playback_controls.dart';
import '../../../quran/presentation/widgets/reciter_avatar.dart';

/// Picks up the last recitation where it stopped. Hidden when there is none,
/// and while something is already loaded (the mini player covers that).
class ContinueListeningCard extends ConsumerWidget {
  const ContinueListeningCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progress = ref.watch(listeningProgressProvider);
    final loaded = ref.watch(currentMediaItemProvider).valueOrNull != null;
    if (progress == null || loaded) return const SizedBox.shrink();

    final l10n = context.l10n;
    final reciter = progress.reciter;
    final accent = AppColors.primaryOnBg(context);
    final muted = AppColors.mutedText(context);
    final place =
        progress.isRange
            ? l10n.continueListeningAyah(progress.rangeAyah!)
            : formatPlaybackDuration(progress.position);

    void resume() {
      // Keep the reciter shown elsewhere in step with the one that plays.
      ref.read(selectedReciterProvider.notifier).setSelectedReciter(reciter);
      ref.read(quranAudioHandlerProvider).resumeListening(progress);
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: GlassCard(
        onTap: resume,
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            ReciterAvatar(reciterId: reciter.id, name: reciter.name, size: 52),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.continueListeningTitle,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.goldAccent(context),
                    ),
                  ),
                  Text(
                    surahDisplayName(
                      progress.chapterNumber,
                      arabic: isArabicLocale(context),
                    ),
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: AppColors.heading(context),
                    ),
                  ),
                  Text(
                    '${localizedReciterName(context: context, arabicName: reciter.arabicName, englishName: reciter.name)} • $place',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 13, color: muted),
                  ),
                  if (!progress.isRange) ...[
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(2),
                      child: LinearProgressIndicator(
                        value: progress.fraction,
                        minHeight: 4,
                        color: accent,
                        backgroundColor: AppColors.hairline(context),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 12),
            Icon(Icons.play_circle_fill_rounded, size: 44, color: accent),
          ],
        ),
      ),
    );
  }
}
