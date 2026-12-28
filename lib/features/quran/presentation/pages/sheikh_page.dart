import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/context_l10n_extension.dart';
import '../../../../core/localization/display_names.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/app_background.dart';
import '../../../../shared/widgets/number_seal.dart';
import '../../data/surah_names.dart';
import '../../models/sheikh.dart';
import '../../service/quran_audio_service.dart';
import '../controllers/quran_providers.dart';
import '../widgets/surah_download_button.dart';
import 'sheikhs_page.dart';

/// One sheikh: photo, recordings to choose from, and the surahs of the
/// chosen recording to play or download.
///
/// Playing here also makes the recording the app's selected reciter, so the
/// player, the surah pages and the reciter picker all agree on who is reading.
class SheikhPage extends ConsumerStatefulWidget {
  const SheikhPage({super.key, required this.sheikh});

  final Sheikh sheikh;

  @override
  ConsumerState<SheikhPage> createState() => _SheikhPageState();
}

class _SheikhPageState extends ConsumerState<SheikhPage> {
  late SheikhRecording _recording = widget.sheikh.recordings.first;

  Future<void> _play(int surah) async {
    final handler = ref.read(quranAudioHandlerProvider);
    final messenger = ScaffoldMessenger.of(context);
    final l10n = context.l10n;
    try {
      // Playback first: once it has the new reciter, the app-wide listener
      // that restarts the current surah on a reciter change does nothing.
      final started = handler.playSurah(surah, reciter: _recording.reciter);
      _selectReciter();
      await started;
    } catch (e) {
      debugPrint('Error playing surah $surah: $e');
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(
          content: Text(l10n.failedToPlayChapterAudioRetry),
          backgroundColor: Colors.red,
          action: SnackBarAction(
            label: l10n.retryAction,
            textColor: Colors.white,
            onPressed: () => _play(surah),
          ),
        ),
      );
    }
  }

  void _selectReciter() {
    final reciter = _recording.reciter;
    final previous = ref.read(selectedReciterProvider);
    if (previous?.id == reciter.id) return;
    ref.read(recentRecitersProvider.notifier).recordSwitch(previous, reciter);
    ref.read(selectedReciterProvider.notifier).setSelectedReciter(reciter);
  }

  /// Unstarring clears every recording, as any one of them stars the sheikh.
  Future<void> _toggleFavorite() async {
    final notifier = ref.read(favoriteRecitersProvider.notifier);
    final favorites = ref.read(favoriteRecitersProvider);
    if (!widget.sheikh.isFavorite(favorites)) {
      return notifier.toggle(_recording.key);
    }
    for (final r in widget.sheikh.recordings) {
      if (favorites.contains(r.key)) await notifier.toggle(r.key);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final sheikh = widget.sheikh;
    final arabic = isArabicLocale(context);
    final favorite = sheikh.isFavorite(ref.watch(favoriteRecitersProvider));
    final heading = AppColors.heading(context);
    final surahs = QuranAudioService.surahsOf(_recording.key);

    // The handler reports the reciter only by its display label, so ask it
    // directly which recording is loaded; the media item says when to rebuild.
    final item = ref.watch(currentMediaItemProvider).valueOrNull;
    final playback = ref.watch(playbackStateProvider).valueOrNull;
    final handler = ref.watch(quranAudioHandlerProvider);
    final activeSurah =
        handler.currentReciter?.relativePath == _recording.key
            ? (item?.extras?['chapterNumber'] as int?)
            : null;

    return SurahDownloadOutcomeListener(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        extendBodyBehindAppBar: true,
        appBar: AppBar(
          actions: [
            IconButton(
              onPressed: _toggleFavorite,
              tooltip:
                  favorite
                      ? l10n.removeFavoriteReciterTooltip
                      : l10n.addFavoriteReciterTooltip,
              icon: Icon(
                favorite ? Icons.star_rounded : Icons.star_border_rounded,
                color: favorite ? AppColors.goldAccent(context) : null,
              ),
            ),
          ],
        ),
        body: AppBackground(
          child: SafeArea(
            child: CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  sliver: SliverList.list(
                    children: [
                      Center(child: SheikhPhoto(sheikh: sheikh, size: 148)),
                      const SizedBox(height: 12),
                      Text(
                        localizedReciterName(
                          context: context,
                          arabicName: sheikh.arabicName,
                          englishName: sheikh.name,
                        ),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: heading,
                        ),
                      ),
                      const SizedBox(height: 20),
                      _SectionTitle(l10n.sheikhRecordingsTitle),
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          for (final r in sheikh.recordings)
                            ChoiceChip(
                              label: Text(localizedReciterStyle(l10n, r.style)),
                              selected: r == _recording,
                              onSelected: (_) => setState(() => _recording = r),
                            ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      _SectionTitle(
                        l10n.sheikhSurahsTitle,
                        detail: l10n.sheikhSurahsAvailable(surahs.length),
                      ),
                    ],
                  ),
                ),
                SliverPadding(
                  // Clear of the mini player.
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 144),
                  sliver: SliverList.builder(
                    itemCount: surahs.length,
                    itemBuilder: (_, i) {
                      final surah = surahs[i];
                      final active = surah == activeSurah;
                      final playing = active && (playback?.playing ?? false);
                      final name = surahDisplayName(surah, arabic: arabic);
                      void onTap() {
                        if (playing) {
                          handler.pause();
                        } else if (active &&
                            handler.canResume &&
                            !handler.isRangeMode) {
                          handler.play();
                        } else {
                          _play(surah);
                        }
                      }

                      final accent = AppColors.primaryOnBg(context);
                      return ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 4,
                        ),
                        leading: NumberSeal(label: '$surah', size: 34),
                        title: Text(
                          name,
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: active ? accent : heading,
                          ),
                        ),
                        onTap: onTap,
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SurahDownloadButton(
                              reciterKey: _recording.key,
                              surah: surah,
                            ),
                            IconButton(
                              onPressed: onTap,
                              tooltip:
                                  playing
                                      ? l10n.pauseSurahTooltip(name)
                                      : l10n.playSurahTooltip(name),
                              icon:
                                  active && isPlaybackLoading(playback)
                                      ? const SizedBox.square(
                                        dimension: 24,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2.5,
                                        ),
                                      )
                                      : Icon(
                                        playing
                                            ? Icons.pause_circle_filled_rounded
                                            : Icons.play_circle_fill_rounded,
                                        size: 32,
                                        color: accent,
                                      ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text, {this.detail});

  final String text;
  final String? detail;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColors.heading(context),
              ),
            ),
          ),
          if (detail != null)
            Text(
              detail!,
              style: TextStyle(
                fontSize: 13,
                color: AppColors.mutedText(context),
              ),
            ),
        ],
      ),
    );
  }
}
