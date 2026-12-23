import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/localization/context_l10n_extension.dart';
import '../../../../core/theme/app_colors.dart';
import '../../service/quran_audio_handler.dart';

String formatPlaybackSpeed(double speed) =>
    '${speed == speed.roundToDouble() ? speed.toInt() : speed}×';

void _showOptions(
  BuildContext context, {
  required String title,
  required List<Widget> Function(BuildContext sheetContext) options,
}) {
  showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    backgroundColor: AppColors.surface(context),
    isScrollControlled: true,
    builder:
        (sheetContext) => SafeArea(
          top: false,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(
                      title,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: AppColors.heading(context),
                      ),
                    ),
                  ),
                ),
                ...options(sheetContext),
                const SizedBox(height: 8),
              ],
            ),
          ),
        ),
  );
}

class PlaybackSpeedButton extends StatelessWidget {
  const PlaybackSpeedButton({
    super.key,
    required this.handler,
    required this.color,
  });

  final QuranAudioHandler handler;
  final Color color;

  void _open(BuildContext context) {
    final l10n = context.l10n;
    _showOptions(
      context,
      title: l10n.playbackSpeedTitle,
      options:
          (sheetContext) => [
            for (final speed in kPlaybackSpeeds)
              ListTile(
                title: Text(
                  speed == 1
                      ? '${formatPlaybackSpeed(speed)} (${l10n.playbackSpeedNormal})'
                      : formatPlaybackSpeed(speed),
                ),
                trailing:
                    handler.player.speed == speed
                        ? Icon(
                          Icons.check_rounded,
                          color: AppColors.primaryOnBg(context),
                        )
                        : null,
                onTap: () {
                  handler.setSpeed(speed);
                  Navigator.of(sheetContext).pop();
                },
              ),
          ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<double>(
      stream: handler.player.speedStream,
      initialData: handler.player.speed,
      builder: (context, snapshot) {
        final speed = snapshot.data ?? 1;
        return Tooltip(
          message: context.l10n.playbackSpeedTitle,
          child: TextButton.icon(
            onPressed: () => _open(context),
            style: TextButton.styleFrom(
              foregroundColor: speed == 1 ? color : AppColors.gold,
            ),
            icon: const Icon(Icons.speed_rounded, size: 20),
            label: Text(formatPlaybackSpeed(speed)),
          ),
        );
      },
    );
  }
}

/// Opens the sleep timer choices, and counts down while one is running.
class SleepTimerButton extends StatefulWidget {
  const SleepTimerButton({
    super.key,
    required this.handler,
    required this.color,
  });

  final QuranAudioHandler handler;
  final Color color;

  @override
  State<SleepTimerButton> createState() => _SleepTimerButtonState();
}

class _SleepTimerButtonState extends State<SleepTimerButton> {
  static const _minuteChoices = [15, 30, 60];
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    widget.handler.sleepTimer.addListener(_onTimerChanged);
    _onTimerChanged();
  }

  void _onTimerChanged() {
    _ticker?.cancel();
    _ticker =
        widget.handler.sleepTimer.value?.endsAt == null
            ? null
            : Timer.periodic(const Duration(seconds: 10), (_) {
              if (mounted) setState(() {});
            });
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    widget.handler.sleepTimer.removeListener(_onTimerChanged);
    _ticker?.cancel();
    super.dispose();
  }

  void _open() {
    final l10n = context.l10n;
    final handler = widget.handler;
    _showOptions(
      context,
      title: l10n.sleepTimerTitle,
      options: (sheetContext) {
        void choose(VoidCallback action) {
          action();
          Navigator.of(sheetContext).pop();
        }

        return [
          for (final minutes in _minuteChoices)
            ListTile(
              leading: const Icon(Icons.schedule_rounded),
              title: Text(l10n.sleepTimerMinutes(minutes)),
              onTap:
                  () => choose(
                    () => handler.startSleepTimer(Duration(minutes: minutes)),
                  ),
            ),
          ListTile(
            leading: const Icon(Icons.last_page_rounded),
            title: Text(
              handler.isRangeMode
                  ? l10n.sleepTimerEndOfRange
                  : l10n.sleepTimerEndOfSurah,
            ),
            onTap: () => choose(handler.sleepAtEndOfTrack),
          ),
          if (handler.sleepTimer.value != null)
            ListTile(
              leading: const Icon(Icons.timer_off_outlined),
              title: Text(l10n.sleepTimerOff),
              onTap: () => choose(handler.cancelSleepTimer),
            ),
        ];
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final timer = widget.handler.sleepTimer.value;
    final endsAt = timer?.endsAt;
    final String label;
    if (timer == null) {
      label = l10n.sleepTimerTitle;
    } else if (endsAt == null) {
      label = l10n.sleepTimerEndShort;
    } else {
      final seconds = endsAt.difference(DateTime.now()).inSeconds;
      label = l10n.sleepTimerMinutesShort((seconds / 60).ceil().clamp(1, 60));
    }
    return TextButton.icon(
      onPressed: _open,
      style: TextButton.styleFrom(
        foregroundColor: timer == null ? widget.color : AppColors.gold,
      ),
      icon: const Icon(Icons.bedtime_rounded, size: 20),
      label: Text(label),
    );
  }
}
