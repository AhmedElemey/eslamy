import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/localization/context_l10n_extension.dart';
import '../../../../core/localization/display_names.dart';
import '../../../../core/localization/error_localizer.dart';
import '../../../../core/notifications/notification_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/app_background.dart';
import '../../../../shared/widgets/glass_card.dart';
import '../../../../shared/widgets/list_error_view.dart';
import '../../../../shared/widgets/number_seal.dart';
import '../../../quran/models/quran_models.dart';
import '../../../quran/presentation/controllers/quran_providers.dart';
import '../../../quran/service/quran_local_source.dart';
import '../../../settings/service/settings_database.dart';
import '../controllers/hifz_providers.dart';
import 'hifz_review_page.dart';
import 'hifz_surah_page.dart';

const _hifzReviewNotificationId = 1002;
const _hifzReviewTimeKey = 'hifz_review_time';

class HifzPage extends ConsumerWidget {
  const HifzPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textAsync = ref.watch(quranTextProvider);
    final hifz = ref.watch(hifzProvider);
    final l10n = context.l10n;

    return Scaffold(
      backgroundColor: Colors.transparent,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: Text(l10n.hifzTrackerTitle),
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications_outlined),
            tooltip: l10n.setReviewReminderTooltip,
            onPressed: () => _pickReviewTime(context),
          ),
        ],
      ),
      body: AppBackground(
        child: SafeArea(
          child: textAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error:
                (e, _) => ListErrorView(
                  message: l10n.failedToLoadSurahsWithError(
                    localizedError(l10n, e),
                  ),
                  onRetry: () => ref.invalidate(quranTextProvider),
                ),
            data: (text) => _buildList(context, text, hifz, ref),
          ),
        ),
      ),
    );
  }

  Widget _buildList(
    BuildContext context,
    QuranText text,
    HifzState hifz,
    WidgetRef ref,
  ) {
    final l10n = context.l10n;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.hifzAyahsProgress(hifz.ayahCount, text.ayahCount),
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: hifz.ayahCount / text.ayahCount,
                  minHeight: 8,
                  backgroundColor: AppColors.primary.withValues(alpha: 0.15),
                  color: AppColors.primary,
                ),
              ),
              if (hifz.reviews.isNotEmpty) ...[
                const SizedBox(height: 12),
                _ReviewCard(hifz: hifz),
              ],
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            itemCount: text.surahs.length,
            itemBuilder: (context, index) {
              final surah = text.surahs[index];
              return _SurahTile(
                surah: surah,
                memorized: hifz.ayahsOf(surah.number).length,
              );
            },
          ),
        ),
      ],
    );
  }

  Future<void> _pickReviewTime(BuildContext context) async {
    final db = SettingsDatabase();
    final current = await db.getTimeValue(_hifzReviewTimeKey);
    if (!context.mounted) return;
    final l10n = context.l10n;

    final picked = await showTimePicker(
      context: context,
      initialTime: current ?? const TimeOfDay(hour: 20, minute: 0),
    );
    if (picked == null) return;

    await db.setTimeValue(_hifzReviewTimeKey, picked);
    await NotificationService().requestPermissions();
    await NotificationService().scheduleDaily(
      id: _hifzReviewNotificationId,
      time: picked,
      title: l10n.hifzReviewNotificationTitle,
      body: l10n.hifzReviewNotificationBody,
    );

    if (!context.mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(l10n.dailyReviewReminderScheduled)));
  }
}

class _ReviewCard extends StatelessWidget {
  const _ReviewCard({required this.hifz});

  final HifzState hifz;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final now = DateTime.now();
    final due = hifz.dueReviews(now).length;
    final next = hifz.nextReviewDay(now);
    return GlassCard(
      borderRadius: 16,
      padding: const EdgeInsets.all(12),
      onTap:
          due == 0
              ? null
              : () => Navigator.of(
                context,
              ).push(MaterialPageRoute(builder: (_) => const HifzReviewPage())),
      child: Row(
        children: [
          const IconSeal(icon: Icons.replay_rounded),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  due == 0 ? l10n.hifzReviewNone : l10n.hifzReviewTitle,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                Text(
                  due > 0
                      ? l10n.hifzReviewDue(due)
                      : next == null
                      ? ''
                      : l10n.hifzReviewNext(formatReviewDay(context, next)),
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.mutedText(context),
                  ),
                ),
              ],
            ),
          ),
          if (due > 0)
            Icon(chevronFor(context), color: AppColors.mutedText(context)),
        ],
      ),
    );
  }
}

String formatReviewDay(BuildContext context, DateTime day) =>
    MaterialLocalizations.of(
      context,
    ).formatMediumDate(DateTime(day.year, day.month, day.day));

class _SurahTile extends ConsumerWidget {
  const _SurahTile({required this.surah, required this.memorized});

  final QuranChapter surah;
  final int memorized;

  void _open(BuildContext context) {
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => HifzSurahPage(surah: surah)));
  }

  Future<void> _toggleAll(BuildContext context, WidgetRef ref) async {
    // One tap must not replace the ayahs picked one by one.
    if (memorized > 0 && memorized < surah.numberOfAyahs) {
      _open(context);
      return;
    }
    final controller = ref.read(hifzProvider.notifier);
    if (memorized == 0) {
      await controller.setAyahs(surah.number, {
        for (var i = 1; i <= surah.numberOfAyahs; i++) i,
      });
      return;
    }
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder:
          (dialogContext) => AlertDialog(
            title: Text(l10n.hifzRemoveSurahTitle),
            content: Text(l10n.hifzRemoveSurahBody),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: Text(l10n.cancel),
              ),
              FilledButton(
                onPressed: () => Navigator.of(dialogContext).pop(true),
                child: Text(l10n.hifzRemoveAction),
              ),
            ],
          ),
    );
    if (confirmed == true) await controller.setAyahs(surah.number, const {});
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isWhole = memorized == surah.numberOfAyahs;
    return ListTile(
      leading: SizedBox(
        width: 32,
        child: Text('${surah.number}', textAlign: TextAlign.center),
      ),
      title: Text(
        localizedChapterName(
          context: context,
          arabicName: surah.name,
          englishName: surah.englishName,
        ),
      ),
      subtitle: Text(
        memorized == 0
            ? context.l10n.versesCount(surah.numberOfAyahs)
            : context.l10n.hifzSurahAyahs(memorized, surah.numberOfAyahs),
        style: TextStyle(
          color: memorized == 0 ? null : AppColors.primaryOnBg(context),
        ),
      ),
      trailing: Checkbox(
        value:
            isWhole
                ? true
                : memorized == 0
                ? false
                : null,
        tristate: true,
        activeColor: AppColors.primary,
        onChanged: (_) => _toggleAll(context, ref),
      ),
      onTap: () => _open(context),
    );
  }
}
