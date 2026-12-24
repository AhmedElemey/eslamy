import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/context_l10n_extension.dart';
import '../../../../core/localization/error_localizer.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widget/widget_content.dart';
import '../../../../core/widget/widget_content_builder.dart';
import '../../../../core/widget/widget_content_kind.dart';
import '../../../../core/widget/widget_data_service.dart';
import '../../../../shared/widgets/app_background.dart';
import '../../../../shared/widgets/glass_card.dart';
import '../../../duas/presentation/controllers/azkar_providers.dart';
import '../../../hijri_calendar/service/hijri_calendar_service.dart';
import '../../../prayer_times/presentation/controllers/prayer_times_providers.dart';
import '../../../quran/presentation/controllers/quran_providers.dart';
import '../controllers/widget_preferences_providers.dart';

/// Lets the user pick which content kinds rotate through the home-screen
/// widget, with a live preview of each kind styled exactly like the native
/// widget (EslamyWidget.swift / EslamyWidgetProvider.kt) so what's shown
/// here is what actually ends up on the widget.
class WidgetCustomizationPage extends ConsumerWidget {
  const WidgetCustomizationPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final enabledAsync = ref.watch(widgetPreferencesProvider);

    final now = DateTime.now();
    final config = ref.watch(prayerTimesProvider.select((s) => s.config));
    final date = WidgetContentBuilder.compactDate(now, l10n);

    final contents = <WidgetContentKind, WidgetContent?>{
      WidgetContentKind.prayer:
          config == null
              ? null
              : WidgetContentBuilder.prayer(config, now, l10n),
      WidgetContentKind.ayah: ref
          .watch(ayahOfTheDayProvider)
          .maybeWhen(
            data: (ayah) => WidgetContentBuilder.ayah(ayah, l10n),
            orElse: () => null,
          ),
      WidgetContentKind.dua: ref
          .watch(duaOfTheDayProvider)
          .maybeWhen(
            data: (dua) => WidgetContentBuilder.dua(dua, l10n),
            orElse: () => null,
          ),
      WidgetContentKind.hijri: WidgetContentBuilder.hijri(
        ref.watch(hijriCalendarServiceProvider),
        now,
        l10n,
      ),
    };

    return Scaffold(
      backgroundColor: Colors.transparent,
      extendBodyBehindAppBar: true,
      appBar: AppBar(title: Text(l10n.sectionHomeWidget)),
      body: AppBackground(
        child: SafeArea(
          child: enabledAsync.when(
            data: (enabledKinds) {
              final enabledSet = enabledKinds.toSet();
              return ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                children: [
                  Text(
                    l10n.widgetCustomizationIntro,
                    style: theme.textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 14),
                  const _AddToHomeScreenButton(),
                  // iOS decides for itself when its widget changes.
                  if (defaultTargetPlatform == TargetPlatform.android) ...[
                    const _TurnCard(),
                    const SizedBox(height: 14),
                  ],
                  for (final kind in WidgetContentKind.values) ...[
                    _WidgetKindCard(
                      kind: kind,
                      enabled: enabledSet.contains(kind),
                      content: contents[kind],
                      schedule:
                          kind == WidgetContentKind.prayer && config != null
                              ? WidgetContentBuilder.prayerSchedule(
                                config,
                                now,
                                l10n,
                              )
                              : const [],
                      date: date,
                      onToggle: (value) {
                        if (!value && enabledSet.length <= 1) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                l10n.widgetCustomizationMinimumOneRequired,
                              ),
                            ),
                          );
                          return;
                        }
                        ref
                            .read(widgetPreferencesProvider.notifier)
                            .toggle(kind);
                      },
                    ),
                    const SizedBox(height: 14),
                  ],
                  Text(
                    l10n.widgetCustomizationLockScreenNote,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: AppColors.mutedText(context),
                    ),
                  ),
                ],
              );
            },
            loading: () => const Center(child: CircularProgressIndicator()),
            error:
                (e, _) => Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      l10n.genericErrorWithMessage(localizedError(l10n, e)),
                    ),
                  ),
                ),
          ),
        ),
      ),
    );
  }
}

/// How often the rotating widget moves on by itself.
class _TurnCard extends ConsumerWidget {
  const _TurnCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final chosen = ref.watch(widgetTurnSecondsProvider).valueOrNull;
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.widgetTurnTitle, style: theme.textTheme.titleMedium),
          const SizedBox(height: 4),
          Text(
            l10n.widgetTurnDescription,
            style: theme.textTheme.bodySmall?.copyWith(
              color: AppColors.mutedText(context),
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final seconds in WidgetTurnSecondsController.options)
                ChoiceChip(
                  label: Text(switch (seconds) {
                    0 => l10n.widgetTurnOff,
                    60 => l10n.widgetTurnMinute,
                    _ => l10n.widgetTurnSeconds(seconds),
                  }),
                  // Without it all four fit on one line.
                  showCheckmark: false,
                  selected: seconds == chosen,
                  onSelected:
                      (_) => ref
                          .read(widgetTurnSecondsProvider.notifier)
                          .choose(seconds),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _WidgetKindCard extends StatelessWidget {
  const _WidgetKindCard({
    required this.kind,
    required this.enabled,
    required this.content,
    required this.onToggle,
    required this.schedule,
    required this.date,
  });

  final WidgetContentKind kind;
  final bool enabled;
  final WidgetContent? content;
  final ValueChanged<bool> onToggle;

  /// The day's prayers, only for [WidgetContentKind.prayer].
  final List<PrayerScheduleEntry> schedule;
  final String date;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(kind.icon, color: AppColors.primary, size: 17),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  kind.label(l10n),
                  style: theme.textTheme.titleMedium,
                ),
              ),
              Switch(value: enabled, onChanged: onToggle),
            ],
          ),
          if (enabled) ...[
            const SizedBox(height: 12),
            content == null
                ? SizedBox(
                  height: 96,
                  child: Center(child: Text(l10n.loadingEllipsis)),
                )
                : _WidgetPreview(
                  content: content!,
                  schedule: schedule,
                  date: date,
                ),
          ],
        ],
      ),
    );
  }
}

/// Offers to put the widget on the home screen, where the launcher allows it.
class _AddToHomeScreenButton extends StatefulWidget {
  const _AddToHomeScreenButton();

  @override
  State<_AddToHomeScreenButton> createState() => _AddToHomeScreenButtonState();
}

class _AddToHomeScreenButtonState extends State<_AddToHomeScreenButton> {
  final _supported = WidgetDataService.canAddToHomeScreen();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: _supported,
      builder: (context, snapshot) {
        if (snapshot.data != true) return const SizedBox.shrink();
        final l10n = context.l10n;
        return Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l10n.widgetAddToHomeScreen,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed:
                          () => WidgetDataService.addToHomeScreen(
                            prayerOnly: true,
                          ),
                      icon: const Icon(Icons.access_time_rounded),
                      label: Text(l10n.widgetAddPrayerTimes),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed:
                          () => WidgetDataService.addToHomeScreen(
                            prayerOnly: false,
                          ),
                      icon: const Icon(Icons.auto_awesome_motion_outlined),
                      label: Text(l10n.widgetAddRotating),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                l10n.widgetAddNote,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.mutedText(context),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Mirrors the Android widget (eslamy_widget_layout.xml and
/// eslamy_widget_prayer_layout.xml): emerald card, gold for what is next.
/// Like the widget, it follows the phone's dark mode, not the app's theme.
class _WidgetPreview extends StatelessWidget {
  const _WidgetPreview({
    required this.content,
    required this.schedule,
    required this.date,
  });

  static const _muted = Color(0xFFB7D5CA);

  final WidgetContent content;
  final List<PrayerScheduleEntry> schedule;
  final String date;

  @override
  Widget build(BuildContext context) {
    final arabicText =
        content.kind == WidgetContentKind.ayah ||
        content.kind == WidgetContentKind.dua;
    final dark =
        MediaQuery.platformBrightnessOf(context) == Brightness.dark;
    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(minHeight: 96),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        border: dark ? Border.all(color: const Color(0x1FFFFFFF)) : null,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors:
              dark
                  ? const [Color(0xFF182A24), Color(0xFF0A1311)]
                  : const [Color(0xFF0F6B54), Color(0xFF0A3B31)],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  content.kicker,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.gold,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(date, style: const TextStyle(color: _muted, fontSize: 12)),
            ],
          ),
          const SizedBox(height: 8),
          if (arabicText)
            SizedBox(
              width: double.infinity,
              child: Text(
                content.primary,
                textDirection: TextDirection.rtl,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.ayah(
                  context,
                  size: 21,
                ).copyWith(color: Colors.white),
              ),
            )
          else
            Text(
              content.primary,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.w600,
              ),
            ),
          if (schedule.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                color: dark ? const Color(0x12FFFFFF) : const Color(0x38000000),
                borderRadius: BorderRadius.circular(17),
              ),
              child: Row(
                children: [
                  for (final entry in schedule)
                    Expanded(child: _PreviewPrayer(entry: entry)),
                ],
              ),
            ),
          ] else if (content.secondary.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              content.secondary,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: _muted, fontSize: 12),
            ),
          ],
        ],
      ),
    );
  }
}

class _PreviewPrayer extends StatelessWidget {
  const _PreviewPrayer({required this.entry});

  final PrayerScheduleEntry entry;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 5),
      decoration: BoxDecoration(
        color: entry.isNext ? AppColors.gold : null,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Text(
            entry.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color:
                  entry.isNext
                      ? AppColors.primaryDeepest
                      : _WidgetPreview._muted,
              fontSize: 11,
            ),
          ),
          Text(
            entry.time,
            maxLines: 1,
            style: TextStyle(
              color: entry.isNext ? AppColors.primaryDeepest : Colors.white,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
