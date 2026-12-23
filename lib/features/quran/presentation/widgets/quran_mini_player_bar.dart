import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/navigation/now_playing_navigation.dart';
import '../../../../core/theme/app_colors.dart';
import '../../service/quran_audio_handler.dart';
import '../controllers/quran_providers.dart';
import 'playback_controls.dart';
import 'reciter_avatar.dart';

/// Persistent bottom-docked mini player: shown over every screen in the app
/// (plugged into `MyApp`'s root `builder`, not `MainShell`, so pushed detail
/// routes don't hide it) whenever a surah is loaded, playing or paused.
/// Hidden while Now Playing is already the top route so it doesn't cover
/// that page's controls or push a duplicate route.
///
/// This is the in-app (foreground) player surface. While the app is
/// backgrounded, playback is represented instead by the native Android
/// floating overlay bubble (see `bubble_overlay_channel.dart`) — the two are
/// mutually exclusive by construction, since this widget only exists while
/// Flutter is actually rendering a frame.
class QuranMiniPlayerBar extends ConsumerStatefulWidget {
  const QuranMiniPlayerBar({super.key});

  @override
  ConsumerState<QuranMiniPlayerBar> createState() => _QuranMiniPlayerBarState();
}

class _QuranMiniPlayerBarState extends ConsumerState<QuranMiniPlayerBar> {
  static const Color _barColor = AppColors.primaryDeepest;
  static const double _bottomClearance = 70;
  static const double _collapsedSize = 56;

  /// The full bar shows by default, since it is the only sign of what is
  /// playing; collapsing it to a small round button lasts for the rest of the
  /// app session.
  bool _expanded = true;

  @override
  Widget build(BuildContext context) {
    final mediaItem = ref.watch(currentMediaItemProvider).valueOrNull;
    final playbackState = ref.watch(playbackStateProvider).valueOrNull;
    final handler = ref.watch(quranAudioHandlerProvider);
    if (mediaItem == null) return const SizedBox.shrink();

    return ListenableBuilder(
      listenable: Listenable.merge([
        RootRouteTracker.instance.currentRouteName,
        RootRouteTracker.instance.popupOnTop,
      ]),
      builder: (context, _) {
        if (RootRouteTracker.instance.isNowPlaying ||
            RootRouteTracker.instance.popupOnTop.value) {
          return const SizedBox.shrink();
        }

        final padding = MediaQuery.paddingOf(context);
        final playing = playbackState?.playing ?? false;

        final chapterNumber =
            mediaItem.extras?['chapterNumber'] as int? ?? handler.currentSurah;
        final isRangeMode = mediaItem.extras?['ayahNumber'] != null;
        final canGoNext =
            isRangeMode
                ? handler.hasNextInRange
                : chapterNumber < kLastSurahNumber;
        final loading = isPlaybackLoading(playbackState);
        final currentReciter = handler.currentReciter;
        final surahTitle = mediaItem.title;
        final reciterName = mediaItem.artist ?? currentReciter?.name;

        final avatar =
            currentReciter != null
                ? ReciterAvatar(
                  reciterId: currentReciter.id,
                  name: currentReciter.name,
                  size: 44,
                )
                : const SizedBox.square(
                  dimension: 44,
                  child: Icon(Icons.menu_book_rounded, color: Colors.white),
                );

        if (!_expanded) {
          return Positioned(
            right: 16,
            bottom: padding.bottom + _bottomClearance,
            child: Material(
              color: _barColor,
              elevation: 8,
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: () => setState(() => _expanded = true),
                child: SizedBox.square(
                  dimension: _collapsedSize,
                  child: Center(child: avatar),
                ),
              ),
            ),
          );
        }

        return Positioned(
          left: 12,
          right: 12,
          bottom: padding.bottom + _bottomClearance,
          child: Material(
            color: _barColor,
            elevation: 12,
            clipBehavior: Clip.antiAlias,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
              side: BorderSide(color: AppColors.gold.withValues(alpha: 0.25)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: InkWell(
                        onTap: openNowPlayingPage,
                        child: Padding(
                          padding: const EdgeInsetsDirectional.fromSTEB(
                            12,
                            10,
                            8,
                            10,
                          ),
                          child: Row(
                            children: [
                              avatar,
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      surahTitle,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 14,
                                      ),
                                    ),
                                    if (reciterName != null)
                                      Text(
                                        reciterName,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: Colors.white60,
                                          fontSize: 12,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    // Transport buttons keep left-to-right order in Arabic,
                    // matching the phone's own media controls.
                    Row(
                      textDirection: TextDirection.ltr,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        PlayPauseButton(
                          playing: playing,
                          loading: loading,
                          onPressed: playing ? handler.pause : handler.play,
                          color: AppColors.gold,
                          iconColor: _barColor,
                          size: 42,
                        ),
                        IconButton(
                          onPressed: canGoNext ? handler.skipToNext : null,
                          icon: const Icon(Icons.skip_next_rounded),
                          color: Colors.white,
                          disabledColor: Colors.white24,
                        ),
                      ],
                    ),
                    IconButton(
                      onPressed: () => setState(() => _expanded = false),
                      icon: const Icon(Icons.keyboard_arrow_down_rounded),
                      color: Colors.white60,
                    ),
                  ],
                ),
                _ProgressLine(handler: handler),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Thin elapsed-time line along the bar's bottom edge. Display only: seeking
/// is on the Now Playing page, one tap away.
class _ProgressLine extends StatelessWidget {
  const _ProgressLine({required this.handler});

  final QuranAudioHandler handler;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<Duration>(
      stream: handler.player.positionStream,
      builder: (context, _) {
        final total = handler.timelineDuration.inMilliseconds;
        final elapsed = handler.timelinePosition.inMilliseconds;
        return Directionality(
          textDirection: TextDirection.ltr,
          child: LinearProgressIndicator(
            value: total > 0 ? (elapsed / total).clamp(0.0, 1.0) : 0,
            minHeight: 3,
            color: AppColors.gold,
            backgroundColor: Colors.white12,
          ),
        );
      },
    );
  }
}
