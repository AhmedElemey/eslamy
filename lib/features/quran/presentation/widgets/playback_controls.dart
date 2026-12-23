import 'package:flutter/material.dart';

import '../../service/quran_audio_handler.dart';

String formatPlaybackDuration(Duration duration) {
  String twoDigits(int n) => n.toString().padLeft(2, '0');
  final minutes = twoDigits(duration.inMinutes.remainder(60));
  final seconds = twoDigits(duration.inSeconds.remainder(60));
  // Without the hour, any surah over 59 minutes shows just the leftover
  // minutes: Al-Baqara's ~2:05 runtime rendered as "05:39".
  return duration.inHours > 0
      ? '${duration.inHours}:$minutes:$seconds'
      : '$minutes:$seconds';
}

/// Round play/pause button with a progress ring while audio is loading, so a
/// tap on a slow connection doesn't look ignored.
class PlayPauseButton extends StatelessWidget {
  const PlayPauseButton({
    super.key,
    required this.playing,
    required this.loading,
    required this.onPressed,
    required this.color,
    required this.iconColor,
    required this.size,
  });

  final bool playing;
  final bool loading;
  final VoidCallback onPressed;
  final Color color;
  final Color iconColor;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Material(
            color: color,
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: onPressed,
              child: Icon(
                playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                size: size * 0.52,
                color: iconColor,
              ),
            ),
          ),
          if (loading)
            IgnorePointer(
              child: Padding(
                padding: const EdgeInsets.all(3),
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: iconColor,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Seek slider with elapsed/total labels. Seeks once, when the drag ends:
/// seeking on every drag update made streamed audio re-buffer repeatedly.
class PlaybackSeekBar extends StatefulWidget {
  const PlaybackSeekBar({
    super.key,
    required this.handler,
    required this.activeColor,
    required this.labelColor,
  });

  final QuranAudioHandler handler;
  final Color activeColor;
  final Color labelColor;

  @override
  State<PlaybackSeekBar> createState() => _PlaybackSeekBarState();
}

class _PlaybackSeekBarState extends State<PlaybackSeekBar> {
  double? _dragMs;

  @override
  Widget build(BuildContext context) {
    final handler = widget.handler;
    final labelStyle = TextStyle(
      color: widget.labelColor,
      fontSize: 13,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    return StreamBuilder<Duration>(
      stream: handler.player.positionStream,
      builder: (context, _) {
        final duration = handler.timelineDuration;
        final max =
            duration.inMilliseconds > 0
                ? duration.inMilliseconds.toDouble()
                : 1.0;
        final value = (_dragMs ??
                handler.timelinePosition.inMilliseconds.toDouble())
            .clamp(0.0, max);
        return Column(
          children: [
            SliderTheme(
              data: SliderTheme.of(context).copyWith(
                trackHeight: 4,
                thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
                activeTrackColor: widget.activeColor,
                thumbColor: widget.activeColor,
                inactiveTrackColor: widget.labelColor.withValues(alpha: 0.22),
                disabledInactiveTrackColor: widget.labelColor.withValues(
                  alpha: 0.22,
                ),
                disabledThumbColor: widget.labelColor,
              ),
              child: Slider(
                value: value,
                max: max,
                onChanged:
                    duration > Duration.zero
                        ? (v) => setState(() => _dragMs = v)
                        : null,
                onChangeEnd: (v) async {
                  await handler.seekTimeline(Duration(milliseconds: v.round()));
                  if (mounted) setState(() => _dragMs = null);
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    formatPlaybackDuration(
                      Duration(milliseconds: value.round()),
                    ),
                    style: labelStyle,
                  ),
                  Text(formatPlaybackDuration(duration), style: labelStyle),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}
