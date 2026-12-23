import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/context_l10n_extension.dart';
import '../../../../core/notifications/notification_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/app_background.dart';
import '../../../../shared/widgets/glass_card.dart';
import '../../../../shared/widgets/number_input_dialog.dart';
import '../../../settings/service/settings_database.dart';
import '../../models/khatma.dart';
import '../controllers/khatma_providers.dart';
import 'khatma_reader_page.dart';

class KhatmaPage extends ConsumerWidget {
  const KhatmaPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final state = ref.watch(khatmaProvider);
    final khatma = state.current?.on(DateTime.now());

    return Scaffold(
      backgroundColor: Colors.transparent,
      extendBodyBehindAppBar: true,
      appBar: AppBar(title: Text(l10n.khatmaTitle)),
      body: AppBackground(
        child: SafeArea(
          child:
              state.isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : ListView(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    children: [
                      if (khatma == null || khatma.isFinished) ...[
                        if (khatma != null) const _FinishedCard(),
                        const _StartCard(),
                      ] else ...[
                        _TodayCard(khatma: khatma),
                        const SizedBox(height: 12),
                        _ProgressCard(khatma: khatma),
                        const SizedBox(height: 12),
                        const _ReminderCard(),
                        const SizedBox(height: 12),
                        _Actions(khatma: khatma),
                      ],
                      if (state.finishedCount > 0)
                        Padding(
                          padding: const EdgeInsets.only(top: 16),
                          child: Text(
                            l10n.khatmaCompletedCount(state.finishedCount),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: AppColors.mutedText(context),
                            ),
                          ),
                        ),
                    ],
                  ),
        ),
      ),
    );
  }
}

class _FinishedCard extends StatelessWidget {
  const _FinishedCard();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: GlassCard(
        child: Row(
          children: [
            Icon(
              Icons.verified_outlined,
              color: AppColors.goldAccent(context),
              size: 32,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                context.l10n.khatmaFinished,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StartCard extends ConsumerStatefulWidget {
  const _StartCard();

  @override
  ConsumerState<_StartCard> createState() => _StartCardState();
}

class _StartCardState extends ConsumerState<_StartCard> {
  static const _choices = [7, 15, 30, 60];

  int _days = 30;
  bool _starting = false;

  Future<void> _pickDays() async {
    final days = await showNumberInputDialog(
      context,
      title: context.l10n.khatmaCustomDaysTitle,
      min: 1,
      max: Khatma.totalPages,
      initial: _days,
    );
    if (days != null && mounted) setState(() => _days = days);
  }

  Future<void> _start() async {
    setState(() => _starting = true);
    try {
      await ref.read(khatmaProvider.notifier).start(_days);
    } finally {
      if (mounted) setState(() => _starting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isCustom = !_choices.contains(_days);
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.khatmaIntro,
            style: TextStyle(color: AppColors.mutedText(context), height: 1.5),
          ),
          const SizedBox(height: 16),
          Text(
            l10n.khatmaDurationLabel,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final days in _choices)
                ChoiceChip(
                  label: Text(l10n.khatmaDays(days)),
                  selected: _days == days,
                  onSelected: (_) => setState(() => _days = days),
                ),
              ChoiceChip(
                label: Text(
                  isCustom ? l10n.khatmaDays(_days) : l10n.khatmaCustomDays,
                ),
                selected: isCustom,
                onSelected: (_) => _pickDays(),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            l10n.khatmaPagesPerDay(
              l10n.khatmaPages((Khatma.totalPages / _days).ceil()),
            ),
            style: TextStyle(color: AppColors.primaryOnBg(context)),
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _starting ? null : _start,
            child: Text(l10n.khatmaStart),
          ),
        ],
      ),
    );
  }
}

class _TodayCard extends StatelessWidget {
  const _TodayCard({required this.khatma});

  final Khatma khatma;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final done = khatma.isTodayDone;
    final started = khatma.pagesDone > khatma.pagesBeforeDay;
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                done ? Icons.check_circle_rounded : Icons.menu_book_rounded,
                color: AppColors.primaryOnBg(context),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  done ? l10n.khatmaTodayDone : l10n.khatmaTodayTitle,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                l10n.khatmaPages(khatma.todayPages),
                style: TextStyle(color: AppColors.mutedText(context)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            l10n.khatmaPageRange(
              khatma.pagesBeforeDay + 1,
              khatma.todayLastPage,
            ),
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: ((khatma.pagesDone - khatma.pagesBeforeDay) /
                      khatma.todayPages)
                  .clamp(0.0, 1.0),
              minHeight: 8,
              backgroundColor: AppColors.primary.withValues(alpha: 0.15),
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed:
                () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder:
                        (_) => KhatmaReaderPage(
                          fromPage: khatma.nextPage,
                          toPage: khatma.readingLastPage,
                        ),
                  ),
                ),
            icon: const Icon(Icons.auto_stories_rounded),
            label: Text(
              done
                  ? l10n.khatmaReadMore
                  : started
                  ? l10n.khatmaContinue
                  : l10n.khatmaRead,
            ),
          ),
        ],
      ),
    );
  }
}

class _ProgressCard extends StatelessWidget {
  const _ProgressCard({required this.khatma});

  final Khatma khatma;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final fraction = khatma.pagesDone / Khatma.totalPages;
    return GlassCard(
      child: Row(
        children: [
          SizedBox(
            width: 64,
            height: 64,
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox.expand(
                  child: CircularProgressIndicator(
                    value: fraction,
                    strokeWidth: 6,
                    backgroundColor: AppColors.primary.withValues(alpha: 0.15),
                    color: AppColors.primary,
                  ),
                ),
                Text(
                  '${(fraction * 100).floor()}%',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.khatmaProgress(khatma.pagesDone, Khatma.totalPages),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                Text(
                  khatma.daysLeft > 0
                      ? l10n.khatmaDaysLeft(khatma.daysLeft)
                      : l10n.khatmaOverdue,
                  style: TextStyle(color: AppColors.mutedText(context)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The daily wird reminder, the same one as in the settings.
class _ReminderCard extends StatefulWidget {
  const _ReminderCard();

  @override
  State<_ReminderCard> createState() => _ReminderCardState();
}

class _ReminderCardState extends State<_ReminderCard> {
  TimeOfDay? _time;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final time = await SettingsDatabase().getWerdTime();
    if (mounted) setState(() => _time = time);
  }

  Future<void> _pick() async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final picked = await showTimePicker(
      context: context,
      initialTime: _time ?? const TimeOfDay(hour: 20, minute: 0),
    );
    if (picked == null) return;
    await SettingsDatabase().setWerdTime(picked);
    if (mounted) setState(() => _time = picked);
    await NotificationService().requestPermissions();
    await NotificationService().scheduleDaily(
      time: picked,
      title: l10n.khatmaTodayTitle,
      body: l10n.khatmaRead,
    );
    messenger.showSnackBar(
      SnackBar(content: Text(l10n.werdTimeSavedAndScheduled)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return GlassCard(
      onTap: _pick,
      child: Row(
        children: [
          Icon(
            Icons.notifications_outlined,
            color: AppColors.primaryOnBg(context),
          ),
          const SizedBox(width: 12),
          Expanded(child: Text(l10n.khatmaReminder)),
          Text(
            _time?.format(context) ?? l10n.khatmaReminderOff,
            style: TextStyle(color: AppColors.mutedText(context)),
          ),
        ],
      ),
    );
  }
}

class _Actions extends ConsumerWidget {
  const _Actions({required this.khatma});

  final Khatma khatma;

  Future<void> _setPage(BuildContext context, WidgetRef ref) async {
    final page = await showNumberInputDialog(
      context,
      title: context.l10n.khatmaSetPageTitle,
      min: 0,
      max: Khatma.totalPages,
      initial: khatma.pagesDone,
    );
    if (page != null) {
      await ref.read(khatmaProvider.notifier).setPagesDone(page);
    }
  }

  Future<void> _cancel(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder:
          (dialogContext) => AlertDialog(
            title: Text(l10n.khatmaCancel),
            content: Text(l10n.khatmaCancelConfirm),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: Text(l10n.cancel),
              ),
              FilledButton(
                onPressed: () => Navigator.of(dialogContext).pop(true),
                child: Text(l10n.khatmaCancel),
              ),
            ],
          ),
    );
    if (confirmed == true) await ref.read(khatmaProvider.notifier).cancel();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    return Column(
      children: [
        TextButton.icon(
          onPressed: () => _setPage(context, ref),
          icon: const Icon(Icons.edit_outlined, size: 18),
          label: Text(l10n.khatmaSetPage),
        ),
        TextButton(
          onPressed: () => _cancel(context, ref),
          style: TextButton.styleFrom(
            foregroundColor: Theme.of(context).colorScheme.error,
          ),
          child: Text(l10n.khatmaCancel),
        ),
      ],
    );
  }
}
