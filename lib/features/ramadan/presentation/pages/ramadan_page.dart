import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/hijri/umm_al_qura.dart';
import '../../../../core/localization/context_l10n_extension.dart';
import '../../../../core/localization/display_names.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/app_background.dart';
import '../../../../shared/widgets/glass_card.dart';
import '../../../prayer_times/presentation/controllers/prayer_times_providers.dart';
import '../../../prayer_times/presentation/widgets/prayer_name_localizer.dart';
import '../../../settings/presentation/controllers/hijri_adjustment_provider.dart';
import '../../models/ramadan_schedule.dart';
import '../controllers/ramadan_providers.dart';
import '../widgets/ramadan_countdown_card.dart';

/// Ramadan mode: the countdown to imsak or iftar and the month's imsakiya.
class RamadanPage extends ConsumerWidget {
  const RamadanPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final schedule = ref.watch(ramadanScheduleProvider);
    final usingFallback = ref.watch(
      prayerTimesProvider.select((s) => s.usingFallbackLocation),
    );
    return Scaffold(
      backgroundColor: Colors.transparent,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: Text(
          schedule == null
              ? l10n.ramadanTitle
              : l10n.ramadanYearTitle(schedule.hijriYear),
        ),
      ),
      body: AppBackground(
        child: SafeArea(
          child:
              schedule == null
                  ? const Center(child: CircularProgressIndicator())
                  : ListView(
                    padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
                    children: [
                      RamadanCountdownCard(schedule: schedule),
                      if (usingFallback)
                        Padding(
                          padding: const EdgeInsets.only(top: 10),
                          child: Text(
                            l10n.showingCairoFallback,
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ),
                      const SizedBox(height: 14),
                      _Imsakiya(schedule: schedule),
                      const SizedBox(height: 14),
                      const _ImsakSetting(),
                      const SizedBox(height: 14),
                      _StartSetting(hijriYear: schedule.hijriYear),
                    ],
                  ),
        ),
      ),
    );
  }
}

class _Imsakiya extends StatelessWidget {
  const _Imsakiya({required this.schedule});

  final RamadanSchedule schedule;

  static const _prayers = [
    'Fajr',
    'Sunrise',
    'Dhuhr',
    'Asr',
    'Maghrib',
    'Isha',
  ];

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final today = schedule.dayOn(DateTime.now());
    final headerColor = AppColors.primaryOnBg(context);
    return GlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
      child: Table(
        defaultVerticalAlignment: TableCellVerticalAlignment.middle,
        columnWidths: const {0: FlexColumnWidth(1.25)},
        children: [
          TableRow(
            children: [
              for (final label in [
                l10n.ramadanDayColumn,
                l10n.ramadanImsak,
                for (final p in _prayers) localizedPrayerName(l10n, p),
              ])
                _Cell(label, color: headerColor, bold: true),
            ],
          ),
          for (final day in schedule.days)
            TableRow(
              decoration: BoxDecoration(
                color:
                    day == today
                        ? AppColors.primary.withValues(alpha: 0.16)
                        : null,
                border: Border(
                  top: BorderSide(color: AppColors.hairline(context)),
                ),
              ),
              children: [
                _Cell(
                  '${day.number}',
                  detail:
                      '${day.date.day} ${localizedMonthName(l10n, day.date.month)}',
                  bold: true,
                ),
                _Cell(localizedClockTime(l10n, day.imsak, period: false)),
                for (final p in _prayers)
                  _Cell(
                    localizedClockTime(l10n, day.times[p]!, period: false),
                    bold: p == 'Maghrib',
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

/// Shrinks to fit: eight columns leave little room on a narrow phone or with
/// large text.
class _Cell extends StatelessWidget {
  const _Cell(this.text, {this.detail, this.color, this.bold = false});

  final String text;
  final String? detail;
  final Color? color;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 7),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Column(
          children: [
            Text(
              text,
              style: TextStyle(
                fontSize: 13,
                fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
                color: color ?? AppColors.heading(context),
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            if (detail != null)
              Text(
                detail!,
                style: TextStyle(
                  fontSize: 10,
                  color: AppColors.mutedText(context),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ImsakSetting extends ConsumerWidget {
  const _ImsakSetting();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final selected = ref.watch(imsakMinutesProvider);
    return _ChoiceCard(
      title: l10n.ramadanImsakSetting,
      note: l10n.ramadanImsakNote,
      choices: [
        for (final minutes in ImsakMinutesNotifier.options)
          ChoiceChip(
            label: Text(
              minutes == 0
                  ? l10n.ramadanImsakAtFajr
                  : l10n.prayerReminderMinutes(minutes),
            ),
            selected: minutes == selected,
            onSelected:
                (_) => ref.read(imsakMinutesProvider.notifier).set(minutes),
          ),
      ],
    );
  }
}

class _StartSetting extends ConsumerWidget {
  const _StartSetting({required this.hijriYear});

  final int hijriYear;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final selected = ref.watch(hijriAdjustmentProvider);
    return _ChoiceCard(
      title: l10n.ramadanStartSetting,
      note: l10n.ramadanStartNote,
      choices: [
        // A Hijri date that runs ahead reaches Ramadan a day earlier.
        for (final adjustment in const [1, 0, -1])
          ChoiceChip(
            label: Text(
              localizedDayAndMonth(
                l10n,
                UmmAlQura.toGregorian(hijriYear, 9, 1, adjustment: adjustment),
              ),
            ),
            selected: adjustment == selected,
            onSelected:
                (_) =>
                    ref.read(hijriAdjustmentProvider.notifier).set(adjustment),
          ),
      ],
    );
  }
}

class _ChoiceCard extends StatelessWidget {
  const _ChoiceCard({
    required this.title,
    required this.note,
    required this.choices,
  });

  final String title;
  final String note;
  final List<Widget> choices;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: theme.textTheme.titleMedium),
          Text(note, style: theme.textTheme.bodySmall),
          const SizedBox(height: 10),
          Wrap(spacing: 8, runSpacing: 8, children: choices),
        ],
      ),
    );
  }
}
