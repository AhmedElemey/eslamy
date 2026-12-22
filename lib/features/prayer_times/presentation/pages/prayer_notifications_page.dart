import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/localization/context_l10n_extension.dart';
import '../../../../core/notifications/notification_service.dart';
import '../../../../core/notifications/prayer_alert_preferences.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/app_background.dart';
import '../../../../shared/widgets/glass_card.dart';
import '../../../settings/service/settings_database.dart';
import '../controllers/prayer_times_providers.dart';
import '../widgets/prayer_name_localizer.dart';

/// Every prayer alert setting in one place: the master switch, the reminder
/// before each prayer, and how each prayer alerts.
class PrayerNotificationsPage extends ConsumerStatefulWidget {
  const PrayerNotificationsPage({super.key});

  @override
  ConsumerState<PrayerNotificationsPage> createState() =>
      _PrayerNotificationsPageState();
}

class _PrayerNotificationsPageState
    extends ConsumerState<PrayerNotificationsPage>
    with WidgetsBindingObserver {
  PrayerAlertPreferences? _preferences;
  bool _enabled = true;
  bool _exactAlarms = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_load());
    unawaited(_checkExactAlarms());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(_checkExactAlarms());
  }

  Future<void> _load() async {
    final enabled = await SettingsDatabase().getAdhanEnabled();
    final preferences = await SettingsDatabase().getPrayerAlertPreferences();
    if (!mounted) return;
    setState(() {
      _enabled = enabled;
      _preferences = preferences;
    });
  }

  /// Reschedules when access was just granted, so alerts already scheduled
  /// inexactly become exact and the reminders are added.
  Future<void> _checkExactAlarms() async {
    final allowed = await NotificationService().canScheduleExactAlerts();
    if (!mounted || allowed == _exactAlarms) return;
    setState(() => _exactAlarms = allowed);
    if (allowed && _enabled) {
      await ref
          .read(prayerTimesProvider.notifier)
          .applyAlertPreferencesChange();
    }
  }

  Future<void> _allowExactAlarms() async {
    try {
      await NotificationService().requestPermissions();
    } catch (_) {
      // Another request is already showing; resuming re-checks access.
    }
    await _checkExactAlarms();
  }

  Future<void> _update(PrayerAlertPreferences preferences) async {
    setState(() => _preferences = preferences);
    await SettingsDatabase().setPrayerAlertPreferences(preferences);
    if (!mounted) return;
    await ref.read(prayerTimesProvider.notifier).applyAlertPreferencesChange();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final preferences = _preferences;

    return Scaffold(
      backgroundColor: Colors.transparent,
      extendBodyBehindAppBar: true,
      appBar: AppBar(title: Text(l10n.prayerNotificationsTitle)),
      body: AppBackground(
        child: SafeArea(
          child:
              preferences == null
                  ? const Center(child: CircularProgressIndicator())
                  : ListView(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                    children: [
                      GlassCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l10n.adhanAlertsTitle,
                              style: theme.textTheme.titleMedium,
                            ),
                            Text(
                              l10n.adhanAlertsDescription,
                              style: theme.textTheme.bodySmall,
                            ),
                            _AdhanToggleRow(
                              onChanged:
                                  (value) => setState(() => _enabled = value),
                            ),
                          ],
                        ),
                      ),
                      if (_enabled) ...[
                        if (!_exactAlarms) ...[
                          const SizedBox(height: 14),
                          _ExactAlarmsNotice(onAllow: _allowExactAlarms),
                        ],
                        const SizedBox(height: 14),
                        _ReminderCard(
                          minutes: preferences.reminderMinutes,
                          onChanged:
                              (minutes) => _update(
                                preferences.withReminderMinutes(minutes),
                              ),
                        ),
                        const SizedBox(height: 14),
                        _PrayerModesCard(
                          preferences: preferences,
                          onChanged:
                              (prayer, mode) =>
                                  _update(preferences.withMode(prayer, mode)),
                        ),
                      ],
                    ],
                  ),
        ),
      ),
    );
  }
}

class _ExactAlarmsNotice extends StatelessWidget {
  const _ExactAlarmsNotice({required this.onAllow});

  final VoidCallback onAllow;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      child: Row(
        children: [
          const Icon(Icons.alarm_off, color: AppColors.gold, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              context.l10n.exactAlarmsDisabledMessage,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
          TextButton(onPressed: onAllow, child: Text(context.l10n.allowButton)),
        ],
      ),
    );
  }
}

class _ReminderCard extends StatelessWidget {
  const _ReminderCard({required this.minutes, required this.onChanged});

  final int minutes;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.prayerReminderTitle, style: theme.textTheme.titleMedium),
          Text(
            l10n.prayerReminderDescription,
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final option in PrayerAlertPreferences.reminderOptions)
                ChoiceChip(
                  label: Text(
                    option == 0
                        ? l10n.prayerReminderOff
                        : l10n.prayerReminderMinutes(option),
                  ),
                  selected: option == minutes,
                  onSelected: (_) => onChanged(option),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PrayerModesCard extends StatelessWidget {
  const _PrayerModesCard({required this.preferences, required this.onChanged});

  final PrayerAlertPreferences preferences;
  final void Function(String prayer, PrayerAlertMode mode) onChanged;

  static const _icons = {
    PrayerAlertMode.adhan: Icons.volume_up_outlined,
    PrayerAlertMode.notification: Icons.notifications_outlined,
    PrayerAlertMode.off: Icons.notifications_off_outlined,
  };

  String _label(AppLocalizations l10n, PrayerAlertMode mode) => switch (mode) {
    PrayerAlertMode.adhan => l10n.prayerAlertModeAdhan,
    PrayerAlertMode.notification => l10n.prayerAlertModeNotification,
    PrayerAlertMode.off => l10n.prayerAlertModeOff,
  };

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.prayerAlertPerPrayerTitle,
            style: theme.textTheme.titleMedium,
          ),
          const SizedBox(height: 6),
          for (final prayer in PrayerAlertPreferences.prayerNames)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          localizedPrayerName(l10n, prayer),
                          style: theme.textTheme.bodyLarge,
                        ),
                        Text(
                          _label(l10n, preferences.modeFor(prayer)),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: AppColors.mutedText(context),
                          ),
                        ),
                      ],
                    ),
                  ),
                  SegmentedButton<PrayerAlertMode>(
                    showSelectedIcon: false,
                    segments: [
                      for (final mode in PrayerAlertMode.values)
                        ButtonSegment(
                          value: mode,
                          icon: Icon(_icons[mode], size: 20),
                          tooltip: _label(l10n, mode),
                        ),
                    ],
                    selected: {preferences.modeFor(prayer)},
                    onSelectionChanged:
                        (selection) => onChanged(prayer, selection.single),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _AdhanToggleRow extends ConsumerStatefulWidget {
  const _AdhanToggleRow({required this.onChanged});

  final ValueChanged<bool> onChanged;

  @override
  ConsumerState<_AdhanToggleRow> createState() => _AdhanToggleRowState();
}

class _AdhanToggleRowState extends ConsumerState<_AdhanToggleRow> {
  bool? _enabled;

  @override
  void initState() {
    super.initState();
    SettingsDatabase().getAdhanEnabled().then((value) {
      if (!mounted) return;
      setState(() => _enabled = value);
    });
  }

  Future<void> _onChanged(bool value) async {
    setState(() => _enabled = value);
    widget.onChanged(value);
    await SettingsDatabase().setAdhanEnabled(value);
    if (value) {
      try {
        await NotificationService().requestPermissions();
      } catch (_) {
        // Permission plumbing is best-effort — a failure here (e.g. another
        // permission request already in flight) must not stop us from still
        // trying to schedule alerts below.
      }
    }
    if (!mounted) return;
    // Apply immediately — schedule or cancel alerts right away instead of
    // waiting for the next cold-start prayer-times load to notice the
    // saved flag.
    await ref.read(prayerTimesProvider.notifier).applyAdhanEnabledChange(value);
    if (!mounted) return;
    if (value) {
      final notificationsOn =
          await NotificationService().areNotificationsEnabled();
      if (!mounted) return;
      if (!notificationsOn) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l10n.notificationsDisabledMessage)),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final enabled = _enabled ?? true;
    return Row(
      children: [
        Expanded(
          // Its own Material, or GlassCard's background hides the ink splash.
          child: Material(
            type: MaterialType.transparency,
            child: SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(context.l10n.enabledLabel),
              value: enabled,
              onChanged: _enabled == null ? null : _onChanged,
            ),
          ),
        ),
        const _AdhanPreviewButton(),
      ],
    );
  }
}

/// Plays a short preview of the bundled adhan recording using its own
/// AudioPlayer instance (kept separate from the Quran feature's shared
/// player) so it doesn't interfere with any Quran playback in progress.
class _AdhanPreviewButton extends StatefulWidget {
  const _AdhanPreviewButton();

  @override
  State<_AdhanPreviewButton> createState() => _AdhanPreviewButtonState();
}

class _AdhanPreviewButtonState extends State<_AdhanPreviewButton> {
  final _player = AudioPlayer();
  StreamSubscription<PlayerState>? _stateSubscription;
  bool _playing = false;

  @override
  void initState() {
    super.initState();
    _stateSubscription = _player.playerStateStream.listen((state) {
      if (!mounted) return;
      if (state.processingState == ProcessingState.completed) {
        setState(() => _playing = false);
      }
    });
  }

  @override
  void dispose() {
    _stateSubscription?.cancel();
    _player.dispose();
    super.dispose();
  }

  Future<void> _toggle() async {
    if (_playing) {
      await _player.stop();
      if (!mounted) return;
      setState(() => _playing = false);
      return;
    }
    setState(() => _playing = true);
    await _player.setAsset('assets/audio/adhan_alafasy.mp3');
    await _player.play();
  }

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip:
          _playing ? context.l10n.stopTooltip : context.l10n.previewTooltip,
      icon: Icon(
        _playing ? Icons.stop_circle_outlined : Icons.play_circle_outline,
      ),
      onPressed: _toggle,
    );
  }
}
