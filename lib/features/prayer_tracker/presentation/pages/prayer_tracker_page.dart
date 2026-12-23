import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/context_l10n_extension.dart';
import '../../../../core/localization/display_names.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/app_background.dart';
import '../../../../shared/widgets/glass_card.dart';
import '../../../prayer_times/presentation/controllers/prayer_times_providers.dart';
import '../../../prayer_times/presentation/widgets/prayer_name_localizer.dart';
import '../../models/prayer_status.dart';
import '../controllers/prayer_tracker_providers.dart';
import '../widgets/prayer_status_style.dart';

/// Records each day's prayers and keeps count of the ones to make up.
class PrayerTrackerPage extends ConsumerStatefulWidget {
  const PrayerTrackerPage({super.key});

  @override
  ConsumerState<PrayerTrackerPage> createState() => _PrayerTrackerPageState();
}

class _PrayerTrackerPageState extends ConsumerState<PrayerTrackerPage> {
  DateTime? _selected;

  Future<void> _pickDay(DateTime selected, DateTime lastDay) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: selected,
      firstDate: DateTime(lastDay.year - 5),
      lastDate: lastDay,
    );
    if (picked != null && mounted) setState(() => _selected = picked);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final now = DateTime.now();
    final config = ref.watch(prayerTimesProvider.select((s) => s.config));
    final tracker = ref.watch(prayerTrackerProvider);
    final lastDay = trackingDay(now, config?.timesFor(now).alertTimes['Fajr']);
    final day = _selected ?? lastDay;

    return Scaffold(
      backgroundColor: Colors.transparent,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: Text(l10n.prayerTrackerTitle),
        actions: [
          IconButton(
            icon: const Icon(Icons.calendar_month_outlined),
            tooltip: l10n.prayerTrackerPickDay,
            onPressed: () => _pickDay(day, lastDay),
          ),
        ],
      ),
      body: AppBackground(
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              _WeekRow(
                lastDay: lastDay,
                selected: day,
                tracker: tracker,
                onSelected: (date) => setState(() => _selected = date),
              ),
              const SizedBox(height: 14),
              _DayCard(
                day: day,
                log: tracker.dayLog(day),
                times: config?.timesFor(day).alertTimes ?? const {},
                now: now,
                onChanged:
                    (prayer, status) => ref
                        .read(prayerTrackerProvider.notifier)
                        .setStatus(day, prayer, status),
              ),
              const SizedBox(height: 10),
              Text(
                l10n.prayerTrackerStreak(tracker.streak(lastDay)),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: AppColors.mutedText(context),
                ),
              ),
              const SizedBox(height: 14),
              _QadaCard(tracker: tracker),
            ],
          ),
        ),
      ),
    );
  }
}

/// The last seven days, each with a ring for how many prayers are settled.
class _WeekRow extends StatelessWidget {
  const _WeekRow({
    required this.lastDay,
    required this.selected,
    required this.tracker,
    required this.onSelected,
  });

  final DateTime lastDay;
  final DateTime selected;
  final PrayerTrackerState tracker;
  final ValueChanged<DateTime> onSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final weekdays = [
      l10n.weekdayMon,
      l10n.weekdayTue,
      l10n.weekdayWed,
      l10n.weekdayThu,
      l10n.weekdayFri,
      l10n.weekdaySat,
      l10n.weekdaySun,
    ];
    return Row(
      children: [
        for (var i = 6; i >= 0; i--)
          if (DateTime(lastDay.year, lastDay.month, lastDay.day - i)
              case final date)
            Expanded(
              child: Material(
                type: MaterialType.transparency,
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => onSelected(date),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      color:
                          DateUtils.isSameDay(date, selected)
                              ? AppColors.primary.withValues(alpha: 0.12)
                              : null,
                    ),
                    child: Column(
                      children: [
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            weekdays[date.weekday - 1],
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.mutedText(context),
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        SizedBox.square(
                          dimension: 34,
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              CircularProgressIndicator(
                                value:
                                    tracker.settledCount(date) /
                                    trackedPrayers.length,
                                strokeWidth: 3,
                                color: AppColors.primaryOnBg(context),
                                backgroundColor: AppColors.hairline(context),
                              ),
                              Center(
                                child: Text(
                                  '${date.day}',
                                  textScaler: TextScaler.noScaling,
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.heading(context),
                                  ),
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
            ),
      ],
    );
  }
}

class _DayCard extends StatelessWidget {
  const _DayCard({
    required this.day,
    required this.log,
    required this.times,
    required this.now,
    required this.onChanged,
  });

  final DateTime day;
  final DayLog log;
  final Map<String, DateTime> times;
  final DateTime now;
  final void Function(String prayer, PrayerStatus? status) onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            localizedDayAndMonth(l10n, day),
            style: theme.textTheme.titleMedium,
          ),
          const SizedBox(height: 6),
          for (final prayer in trackedPrayers)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      localizedPrayerName(l10n, prayer),
                      style: theme.textTheme.bodyLarge,
                    ),
                  ),
                  if (times[prayer] case final time?) ...[
                    Text(
                      localizedClockTime(l10n, time),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: AppColors.mutedText(context),
                      ),
                    ),
                    const SizedBox(width: 12),
                  ],
                  _StatusButton(
                    prayer: prayer,
                    status: log[prayer],
                    enabled: !(times[prayer]?.isAfter(now) ?? false),
                    onChanged: (status) => onChanged(prayer, status),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _StatusButton extends StatelessWidget {
  const _StatusButton({
    required this.prayer,
    required this.status,
    required this.enabled,
    required this.onChanged,
  });

  final String prayer;
  final PrayerStatus? status;
  final bool enabled;
  final ValueChanged<PrayerStatus?> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final status = this.status;
    final color =
        status == null
            ? AppColors.mutedText(context)
            : prayerStatusColor(context, status);
    // Wrapped in a record: PopupMenuButton treats a null value as a dismissal.
    return PopupMenuButton<(PrayerStatus?,)>(
      enabled: enabled,
      tooltip: localizedPrayerName(l10n, prayer),
      onSelected: (choice) => onChanged(choice.$1),
      itemBuilder:
          (context) => [
            for (final option in PrayerStatus.values)
              PopupMenuItem(
                value: (option,),
                child: Row(
                  children: [
                    Icon(
                      prayerStatusIcon(option),
                      size: 20,
                      color: prayerStatusColor(context, option),
                    ),
                    const SizedBox(width: 12),
                    Text(prayerStatusLabel(l10n, option)),
                  ],
                ),
              ),
            if (status != null)
              PopupMenuItem(
                value: (null,),
                child: Text(l10n.prayerStatusClear),
              ),
          ],
      child: Opacity(
        opacity: enabled ? 1 : 0.45,
        child: Container(
          constraints: const BoxConstraints(minWidth: 104, minHeight: 40),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            color: status == null ? null : color.withValues(alpha: 0.14),
            border: Border.all(color: color.withValues(alpha: 0.5)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                status == null ? Icons.add_rounded : prayerStatusIcon(status),
                size: 18,
                color: color,
              ),
              const SizedBox(width: 6),
              Text(
                status == null
                    ? l10n.prayerStatusUnmarked
                    : prayerStatusLabel(l10n, status),
                style: TextStyle(color: color, fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QadaCard extends ConsumerWidget {
  const _QadaCard({required this.tracker});

  final PrayerTrackerState tracker;

  Future<void> _addDays(BuildContext context, WidgetRef ref) async {
    final days = await showDialog<int>(
      context: context,
      builder: (_) => const _AddDaysDialog(),
    );
    if (days == null || days <= 0) return;
    await ref
        .read(prayerTrackerProvider.notifier)
        .addMissed(trackedPrayers, days);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final notifier = ref.read(prayerTrackerProvider.notifier);
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(l10n.qadaTitle, style: theme.textTheme.titleMedium),
              ),
              if (tracker.totalOwed > 0)
                Text(
                  '${tracker.totalOwed}',
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: AppColors.goldAccent(context),
                  ),
                ),
            ],
          ),
          Text(l10n.qadaDescription, style: theme.textTheme.bodySmall),
          const SizedBox(height: 8),
          if (tracker.totalOwed == 0)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(l10n.qadaNone),
            )
          else
            for (final prayer in trackedPrayers)
              Row(
                children: [
                  Expanded(
                    child: Text(
                      localizedPrayerName(l10n, prayer),
                      style: theme.textTheme.bodyLarge,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.add_rounded),
                    tooltip: l10n.qadaAddOne,
                    onPressed: () => notifier.addMissed([prayer], 1),
                  ),
                  SizedBox(
                    width: 44,
                    child: Text(
                      '${tracker.owed(prayer)}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                  TextButton(
                    onPressed:
                        tracker.owed(prayer) == 0
                            ? null
                            : () => notifier.makeUpOne(prayer),
                    child: Text(l10n.qadaMadeUpOne),
                  ),
                ],
              ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () => _addDays(context, ref),
            icon: const Icon(Icons.add_rounded),
            label: Text(l10n.qadaAddDays),
          ),
        ],
      ),
    );
  }
}

class _AddDaysDialog extends StatefulWidget {
  const _AddDaysDialog();

  @override
  State<_AddDaysDialog> createState() => _AddDaysDialogState();
}

class _AddDaysDialogState extends State<_AddDaysDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() => Navigator.of(context).pop(int.tryParse(_controller.text));

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      title: Text(l10n.qadaAddDays),
      content: TextField(
        controller: _controller,
        autofocus: true,
        keyboardType: TextInputType.number,
        inputFormatters: [
          _WesternDigits(),
          FilteringTextInputFormatter.digitsOnly,
          LengthLimitingTextInputFormatter(5),
        ],
        decoration: InputDecoration(
          helperText: l10n.qadaAddDaysHint,
          helperMaxLines: 3,
        ),
        onSubmitted: (_) => _submit(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        FilledButton(onPressed: _submit, child: Text(l10n.addButton)),
      ],
    );
  }
}

/// Arabic keyboards type ٠-٩, which int.parse doesn't read.
class _WesternDigits extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) => newValue.copyWith(
    text: newValue.text.replaceAllMapped(
      RegExp('[٠-٩]'),
      (m) => '${m[0]!.codeUnitAt(0) - 0x660}',
    ),
  );
}
