import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/localization/context_l10n_extension.dart';
import '../../../../core/notifications/adhan_sound.dart';
import '../../../../core/notifications/notification_service.dart';
import '../../../../core/notifications/prayer_alert_preferences.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/app_background.dart';
import '../../../../shared/widgets/glass_card.dart';
import '../../../settings/service/settings_database.dart';
import '../controllers/prayer_times_providers.dart';
import '../widgets/adhan_sound_picker.dart';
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

  // iOS cuts notification sounds at 30 seconds, so it has a single adhan.
  bool get _canChooseSound => defaultTargetPlatform == TargetPlatform.android;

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

  Future<void> _chooseSound([String? prayer]) => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder:
        (_) => _AdhanSoundSheet(
          prayer: prayer,
          initial: _preferences!,
          onChanged:
              (sound) => _update(
                prayer == null
                    ? _preferences!.withSound(sound!)
                    : _preferences!.withPrayerSound(prayer, sound),
              ),
        ),
  );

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
                              showPreview: !_canChooseSound,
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
                        if (_canChooseSound) ...[
                          _AdhanSoundCard(
                            sound: preferences.sound,
                            onTap: _chooseSound,
                          ),
                          const SizedBox(height: 14),
                        ],
                        _PrayerModesCard(
                          preferences: preferences,
                          onChanged:
                              (prayer, mode) =>
                                  _update(preferences.withMode(prayer, mode)),
                          onSoundTap: _canChooseSound ? _chooseSound : null,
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

class _AdhanSoundCard extends StatelessWidget {
  const _AdhanSoundCard({required this.sound, required this.onTap});

  final AdhanSound sound;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.adhanSoundTitle, style: theme.textTheme.titleMedium),
          Text(l10n.adhanSoundDescription, style: theme.textTheme.bodySmall),
          // Its own Material, or GlassCard's background hides the ink splash.
          Material(
            type: MaterialType.transparency,
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.volume_up_outlined),
              title: Text(adhanSoundLabel(context, sound)),
              trailing: const Icon(Icons.expand_more),
              onTap: onTap,
            ),
          ),
        ],
      ),
    );
  }
}

/// Chooses the general adhan, or with a [prayer] that prayer's own, which can
/// also go back to the general one.
class _AdhanSoundSheet extends StatefulWidget {
  const _AdhanSoundSheet({
    required this.prayer,
    required this.initial,
    required this.onChanged,
  });

  final String? prayer;
  final PrayerAlertPreferences initial;

  /// Gets null when the prayer goes back to the general adhan.
  final ValueChanged<AdhanSound?> onChanged;

  @override
  State<_AdhanSoundSheet> createState() => _AdhanSoundSheetState();
}

class _AdhanSoundSheetState extends State<_AdhanSoundSheet> {
  late AdhanSound? _sound =
      widget.prayer == null
          ? widget.initial.sound
          : widget.initial.prayerSounds[widget.prayer];

  void _change(AdhanSound? sound) {
    setState(() => _sound = sound);
    widget.onChanged(sound);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final prayer = widget.prayer;
    final general = widget.initial.sound;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              prayer == null
                  ? l10n.adhanSoundTitle
                  : l10n.adhanSoundForPrayer(localizedPrayerName(l10n, prayer)),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 10),
            if (prayer != null)
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.adhanSoundSameAsOthers),
                subtitle: Text(adhanSoundLabel(context, general)),
                value: _sound == null,
                onChanged: (same) => _change(same ? null : general),
              ),
            if (_sound case final sound?)
              AdhanSoundPicker(sound: sound, onChanged: _change),
          ],
        ),
      ),
    );
  }
}

class _PrayerModesCard extends StatelessWidget {
  const _PrayerModesCard({
    required this.preferences,
    required this.onChanged,
    required this.onSoundTap,
  });

  final PrayerAlertPreferences preferences;
  final void Function(String prayer, PrayerAlertMode mode) onChanged;

  /// Opens the choice of a prayer's adhan; null where there is only one.
  final ValueChanged<String>? onSoundTap;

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
                        if (onSoundTap != null &&
                            preferences.modeFor(prayer) ==
                                PrayerAlertMode.adhan)
                          _PrayerSoundLink(
                            label: adhanSoundLabel(
                              context,
                              preferences.soundFor(prayer),
                            ),
                            onTap: () => onSoundTap!(prayer),
                          )
                        else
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

class _PrayerSoundLink extends StatelessWidget {
  const _PrayerSoundLink({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.primary;
    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Text(
                  label,
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(color: color),
                ),
              ),
              Icon(Icons.expand_more, size: 18, color: color),
            ],
          ),
        ),
      ),
    );
  }
}

class _AdhanToggleRow extends ConsumerStatefulWidget {
  const _AdhanToggleRow({required this.showPreview, required this.onChanged});

  final bool showPreview;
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
        if (widget.showPreview) const AdhanPreviewButton(sound: AdhanSound()),
      ],
    );
  }
}
