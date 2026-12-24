import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/context_l10n_extension.dart';
import '../../../../core/localization/display_names.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../shared/widgets/islamic_pattern_painter.dart';
import '../../../favorites/presentation/controllers/favorites_providers.dart';
import '../../data/surah_names.dart';
import '../../models/quran_models.dart';
import '../../service/quran_audio_handler.dart';
import '../controllers/quran_providers.dart';
import '../widgets/playback_controls.dart';
import '../widgets/playback_options.dart';
import '../widgets/reciter_avatar.dart';
import '../widgets/reciter_selection_widget.dart';

const Color _onPlayer = AppColors.inkDark;
const Color _onPlayerMuted = Color(0xB3E8EEEB);

/// Full "Now Playing" surface — opened by tapping the persistent FAB (or the
/// Android floating bubble, once it foregrounds the app). Reads/controls the
/// single shared `QuranAudioHandler` so it always reflects whatever surah is
/// actually playing, regardless of which screen started it.
class QuranNowPlayingPage extends ConsumerStatefulWidget {
  const QuranNowPlayingPage({super.key});

  @override
  ConsumerState<QuranNowPlayingPage> createState() =>
      _QuranNowPlayingPageState();
}

class _QuranNowPlayingPageState extends ConsumerState<QuranNowPlayingPage> {
  @override
  void initState() {
    super.initState();
    // The heart only reflects saved favorites once they've been loaded.
    Future.microtask(() {
      if (mounted) ref.read(quranFavoritesProvider.notifier).loadFavorites();
    });
  }

  void _openReciterPicker(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const ReciterSelectionDialog(),
    );
  }

  void _seekBy(QuranAudioHandler handler, int seconds) {
    handler.seekTimeline(handler.timelinePosition + Duration(seconds: seconds));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final handler = ref.watch(quranAudioHandlerProvider);
    final mediaItem = ref.watch(currentMediaItemProvider).valueOrNull;
    final playbackState = ref.watch(playbackStateProvider).valueOrNull;
    // What is loaded, falling back to the saved choice before first playback.
    final selectedReciter = ref.watch(selectedReciterProvider);
    final reciter = handler.currentReciter ?? selectedReciter;
    final chaptersAsync = ref.watch(chaptersProvider);

    final chapterNumber =
        mediaItem?.extras?['chapterNumber'] as int? ?? handler.currentSurah;
    final chapterName = chaptersAsync.maybeWhen(
      data: (chapters) {
        for (final c in chapters) {
          if (c.number == chapterNumber) {
            return localizedChapterName(
              context: context,
              arabicName: c.name,
              englishName: c.englishName,
            );
          }
        }
        return null;
      },
      orElse: () => null,
    );
    final playing = playbackState?.playing ?? false;
    final loading = isPlaybackLoading(playbackState);
    final liked = ref.watch(
      quranFavoritesProvider.select(
        (s) => s.favorites.any((f) => f.chapterNumber == chapterNumber),
      ),
    );
    final rangeAyah = mediaItem?.extras?['ayahNumber'] as int?;
    final rangeStart = mediaItem?.extras?['rangeStart'] as int?;
    final rangeEnd = mediaItem?.extras?['rangeEnd'] as int?;
    final isRangeMode = rangeAyah != null;

    // Short phones give up some of the artwork so the controls still fit.
    final screenHeight = MediaQuery.sizeOf(context).height;
    final artworkSize = (screenHeight * (screenHeight < 640 ? 0.2 : 0.25))
        .clamp(110.0, 220.0);

    // Always the deep-emerald look, in light mode too, so the page reads as
    // the player rather than one more list screen.
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.bgDark,
        body: Stack(
          fit: StackFit.expand,
          children: [
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    AppColors.primaryDeep,
                    AppColors.primaryDeepest,
                    AppColors.bgDark,
                  ],
                  stops: [0, 0.5, 1],
                ),
              ),
            ),
            const IslamicPatternOverlay(opacity: 0.05, tileSize: 64),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                child: Column(
                  children: [
                    Row(
                      children: [
                        IconButton(
                          onPressed: () => Navigator.of(context).maybePop(),
                          icon: const Icon(Icons.keyboard_arrow_down_rounded),
                          iconSize: 30,
                          color: _onPlayer,
                        ),
                        Expanded(
                          child: Text(
                            l10n.nowPlayingTitle,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: _onPlayerMuted,
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed:
                              () => ref
                                  .read(quranFavoritesProvider.notifier)
                                  .toggle(
                                    chapterNumber: chapterNumber,
                                    chapterName:
                                        kSurahArabicNames[chapterNumber - 1],
                                    chapterEnglishName:
                                        kSurahEnglishNames[chapterNumber - 1],
                                  ),
                          icon: Icon(
                            liked
                                ? Icons.favorite_rounded
                                : Icons.favorite_border_rounded,
                          ),
                          color: liked ? AppColors.gold : _onPlayer,
                        ),
                      ],
                    ),
                    const Spacer(),
                    _Artwork(reciter: reciter, size: artworkSize),
                    const Spacer(),
                    Text(
                      chapterName ?? mediaItem?.title ?? '',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.naskh(
                        size: 34,
                        weight: FontWeight.w700,
                        color: _onPlayer,
                        height: 1.5,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    if (isRangeMode)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Text(
                          l10n.nowPlayingRangeSubtitle(
                            rangeAyah,
                            rangeStart ?? rangeAyah,
                            rangeEnd ?? rangeAyah,
                          ),
                          style: const TextStyle(
                            color: _onPlayerMuted,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    const SizedBox(height: 8),
                    _ReciterButton(
                      name:
                          reciter == null
                              ? l10n.selectReciterPlaceholder
                              : localizedReciterName(
                                context: context,
                                arabicName: reciter.arabicName,
                                englishName: reciter.name,
                              ),
                      onPressed: () => _openReciterPicker(context),
                    ),
                    const Spacer(),
                    // Media timelines and transport buttons keep their
                    // left-to-right order in Arabic too, like the phone's own
                    // media controls; mirrored, "previous" pointed at "next".
                    Directionality(
                      textDirection: TextDirection.ltr,
                      child: Column(
                        children: [
                          PlaybackSeekBar(
                            handler: handler,
                            activeColor: AppColors.gold,
                            labelColor: _onPlayerMuted,
                          ),
                          const SizedBox(height: 16),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                            children: [
                              _TransportButton(
                                icon: Icons.replay_10_rounded,
                                size: 30,
                                tooltip: l10n.rewindTenSecondsTooltip,
                                onPressed: () => _seekBy(handler, -10),
                              ),
                              _TransportButton(
                                icon: Icons.skip_previous_rounded,
                                size: 38,
                                tooltip:
                                    isRangeMode
                                        ? l10n.nowPlayingPreviousAyahTooltip
                                        : l10n.nowPlayingPreviousSurahTooltip,
                                onPressed:
                                    (isRangeMode
                                            ? handler.hasPreviousInRange
                                            : chapterNumber > kFirstSurahNumber)
                                        ? handler.skipToPrevious
                                        : null,
                              ),
                              PlayPauseButton(
                                playing: playing,
                                loading: loading,
                                onPressed:
                                    playing ? handler.pause : handler.play,
                                color: AppColors.gold,
                                iconColor: AppColors.primaryDeepest,
                                size: 72,
                              ),
                              _TransportButton(
                                icon: Icons.skip_next_rounded,
                                size: 38,
                                tooltip:
                                    isRangeMode
                                        ? l10n.nowPlayingNextAyahTooltip
                                        : l10n.nowPlayingNextSurahTooltip,
                                onPressed:
                                    (isRangeMode
                                            ? handler.hasNextInRange
                                            : chapterNumber < kLastSurahNumber)
                                        ? handler.skipToNext
                                        : null,
                              ),
                              _TransportButton(
                                icon: Icons.forward_10_rounded,
                                size: 30,
                                tooltip: l10n.forwardTenSecondsTooltip,
                                onPressed: () => _seekBy(handler, 10),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: RepeatButton(
                            handler: handler,
                            color: _onPlayerMuted,
                          ),
                        ),
                        Expanded(
                          child: PlaybackSpeedButton(
                            handler: handler,
                            color: _onPlayerMuted,
                          ),
                        ),
                        Expanded(
                          child: SleepTimerButton(
                            handler: handler,
                            color: _onPlayerMuted,
                          ),
                        ),
                        Expanded(
                          child: PlayerOptionButton(
                            icon: Icons.stop_rounded,
                            label: l10n.nowPlayingStopTooltip,
                            color: _onPlayerMuted,
                            onPressed: () async {
                              await handler.stop();
                              if (context.mounted) {
                                Navigator.of(context).maybePop();
                              }
                            },
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Reciter portrait inside two thin gold rings.
class _Artwork extends StatelessWidget {
  const _Artwork({required this.reciter, required this.size});

  final Reciter? reciter;
  final double size;

  @override
  Widget build(BuildContext context) {
    final reciter = this.reciter;
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.gold.withValues(alpha: 0.35)),
        boxShadow: const [
          BoxShadow(color: Color(0x66000000), blurRadius: 40, spreadRadius: 2),
        ],
        color: AppColors.primaryDeepest,
      ),
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: AppColors.gold, width: 2),
        ),
        child:
            reciter != null
                ? ReciterAvatar(
                  reciterId: reciter.id,
                  name: reciter.name,
                  size: size,
                )
                : SizedBox.square(
                  dimension: size,
                  child: Icon(
                    Icons.menu_book_rounded,
                    size: size * 0.45,
                    color: AppColors.gold,
                  ),
                ),
      ),
    );
  }
}

/// The reciter's name as a button, so it is clear that it can be changed.
class _ReciterButton extends StatelessWidget {
  const _ReciterButton({required this.name, required this.onPressed});

  final String name;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: context.l10n.changeReciterLabel,
      child: Material(
        color: Colors.white.withValues(alpha: 0.08),
        shape: StadiumBorder(
          side: BorderSide(color: Colors.white.withValues(alpha: 0.14)),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: _onPlayer,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  context.l10n.changeReciterLabel,
                  style: const TextStyle(
                    color: AppColors.gold,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const Icon(
                  Icons.expand_more_rounded,
                  size: 20,
                  color: AppColors.gold,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TransportButton extends StatelessWidget {
  const _TransportButton({
    required this.icon,
    required this.size,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final double size;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      iconSize: size,
      tooltip: tooltip,
      onPressed: onPressed,
      color: _onPlayer,
      disabledColor: Colors.white24,
      icon: Icon(icon),
    );
  }
}
