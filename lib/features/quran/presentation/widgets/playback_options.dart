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

/// One of the options under the transport buttons: an icon with its current
/// value below it, so four of them fit side by side on a narrow phone.
class PlayerOptionButton extends StatelessWidget {
  const PlayerOptionButton({
    super.key,
    required this.icon,
    required this.label,
    required this.color,
    required this.onPressed,
    this.tooltip,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onPressed;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final button = TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        foregroundColor: color,
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 22),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(label, maxLines: 1, softWrap: false),
          ),
        ],
      ),
    );
    final tooltip = this.tooltip;
    return tooltip == null ? button : Tooltip(message: tooltip, child: button);
  }
}

/// Chooses how many more times the current surah (or ayah range) plays, and
/// shows how many are left.
class RepeatButton extends StatelessWidget {
  const RepeatButton({super.key, required this.handler, required this.color});

  static const List<int?> _choices = [0, 1, 2, null];

  final QuranAudioHandler handler;
  final Color color;

  void _open(BuildContext context) {
    final l10n = context.l10n;
    _showOptions(
      context,
      title:
          handler.isRangeMode ? l10n.repeatRangeTitle : l10n.repeatSurahTitle,
      options:
          (sheetContext) => [
            ListenableBuilder(
              listenable: Listenable.merge([
                handler.repeatsLeft,
                handler.stopAtEnd,
              ]),
              builder:
                  (context, _) => Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (final times in _choices)
                        ListTile(
                          leading: Icon(switch (times) {
                            0 => Icons.arrow_forward_rounded,
                            1 => Icons.repeat_one_rounded,
                            null => Icons.all_inclusive_rounded,
                            _ => Icons.repeat_rounded,
                          }),
                          title: Text(switch (times) {
                            0 => l10n.repeatOff,
                            null => l10n.repeatForever,
                            _ => l10n.repeatTimes(times),
                          }),
                          trailing:
                              handler.repeatsLeft.value == times
                                  ? Icon(
                                    Icons.check_rounded,
                                    color: AppColors.primaryOnBg(context),
                                  )
                                  : null,
                          onTap: () {
                            handler.setRepeatsLeft(times);
                            Navigator.of(sheetContext).pop();
                          },
                        ),
                      // An ayah range always stops at its end.
                      if (!handler.isRangeMode) ...[
                        const Divider(height: 8),
                        SwitchListTile(
                          secondary: const Icon(Icons.stop_circle_outlined),
                          title: Text(l10n.stopAtSurahEnd),
                          subtitle: Text(l10n.stopAtSurahEndHint),
                          value: handler.stopAtEnd.value,
                          onChanged: handler.setStopAtEnd,
                        ),
                      ],
                    ],
                  ),
            ),
          ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return ListenableBuilder(
      listenable: Listenable.merge([handler.repeatsLeft, handler.stopAtEnd]),
      builder: (context, _) {
        final left = handler.repeatsLeft.value;
        final stops = handler.stopAtEnd.value && !handler.isRangeMode;
        return PlayerOptionButton(
          icon: switch (left) {
            null => Icons.all_inclusive_rounded,
            0 when stops => Icons.stop_circle_outlined,
            _ => Icons.repeat_rounded,
          },
          label: switch (left) {
            0 => stops ? l10n.stopAtSurahEndShort : l10n.repeatLabel,
            null => l10n.repeatForeverShort,
            _ => l10n.repeatTimesShort(left),
          },
          color: left == 0 && !stops ? color : AppColors.gold,
          tooltip: l10n.repeatLabel,
          onPressed: () => _open(context),
        );
      },
    );
  }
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
        return PlayerOptionButton(
          icon: Icons.speed_rounded,
          label: formatPlaybackSpeed(speed),
          color: speed == 1 ? color : AppColors.gold,
          tooltip: context.l10n.playbackSpeedTitle,
          onPressed: () => _open(context),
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
    return PlayerOptionButton(
      icon: Icons.bedtime_rounded,
      label: label,
      color: timer == null ? widget.color : AppColors.gold,
      onPressed: _open,
    );
  }
}
