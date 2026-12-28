import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/context_l10n_extension.dart';
import '../../../../core/localization/display_names.dart';
import '../../../../core/theme/app_colors.dart';
import '../../data/surah_names.dart';
import '../../service/quran_audio_service.dart';
import '../controllers/quran_downloads_providers.dart';

/// Download / progress / downloaded toggle for one surah by one reciter.
/// Tap to download, tap again while it runs to cancel, and tap a finished
/// download to remove it (after a confirmation).
class SurahDownloadButton extends ConsumerWidget {
  const SurahDownloadButton({
    super.key,
    required this.reciterKey,
    required this.surah,
    this.color,
  });

  final String reciterKey;
  final int surah;
  final Color? color;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!QuranAudioService.hasSurah(reciterKey, surah)) {
      return const SizedBox(width: 48);
    }
    final l10n = context.l10n;
    final state = ref.watch(quranDownloadsProvider);
    final notifier = ref.read(quranDownloadsProvider.notifier);
    final status = state.statusOf(reciterKey, surah);
    final iconColor = color ?? IconTheme.of(context).color;

    switch (status) {
      case SurahDownloadStatus.notDownloaded:
        return IconButton(
          icon: Icon(Icons.download_for_offline_outlined, color: iconColor),
          tooltip: l10n.downloadSurahTooltip,
          onPressed: () => notifier.download(reciterKey, surah),
        );
      case SurahDownloadStatus.queued:
      case SurahDownloadStatus.downloading:
        final progress = state.progress[(reciterKey: reciterKey, surah: surah)];
        return IconButton(
          tooltip: l10n.downloadingSurahTooltip,
          onPressed: () => notifier.cancel(reciterKey, surah),
          icon: SizedBox(
            width: 24,
            height: 24,
            child: Stack(
              alignment: Alignment.center,
              children: [
                CircularProgressIndicator(
                  value: status == SurahDownloadStatus.queued ? 0 : progress,
                  strokeWidth: 2.5,
                  color: AppColors.primaryOnBg(context),
                  backgroundColor: AppColors.hairline(context),
                ),
                Icon(Icons.close_rounded, size: 14, color: iconColor),
              ],
            ),
          ),
        );
      case SurahDownloadStatus.downloaded:
        return IconButton(
          icon: Icon(
            Icons.download_done_rounded,
            color: AppColors.primaryOnBg(context),
          ),
          tooltip: l10n.downloadedSurahTooltip,
          onPressed: () async {
            final confirmed = await _confirmRemove(context);
            if (confirmed == true) {
              await notifier.delete(reciterKey, surah);
            }
          },
        );
    }
  }

  Future<bool?> _confirmRemove(BuildContext context) {
    final l10n = context.l10n;
    final name = surahDisplayName(surah, arabic: isArabicLocale(context));
    return showDialog<bool>(
      context: context,
      builder:
          (context) => AlertDialog(
            title: Text(l10n.removeDownloadTitle),
            content: Text(l10n.removeDownloadMessage(name)),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: Text(l10n.cancel),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: Text(l10n.removeAction),
              ),
            ],
          ),
    );
  }
}

/// Shows a snackbar when a download finishes or fails, for as long as
/// [child] is on screen. During a "download all" run only failures and the
/// end of the run are reported, so 114 surahs don't mean 114 messages.
class SurahDownloadOutcomeListener extends ConsumerStatefulWidget {
  const SurahDownloadOutcomeListener({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<SurahDownloadOutcomeListener> createState() =>
      _SurahDownloadOutcomeListenerState();
}

class _SurahDownloadOutcomeListenerState
    extends ConsumerState<SurahDownloadOutcomeListener> {
  VoidCallback? _removeListener;

  @override
  void initState() {
    super.initState();
    _removeListener = ref
        .read(quranDownloadsProvider.notifier)
        .addOutcomeListener(_onOutcome);
  }

  @override
  void dispose() {
    _removeListener?.call();
    super.dispose();
  }

  void _onOutcome(SurahAudioKey key, SurahDownloadOutcome outcome) {
    if (!mounted || outcome == SurahDownloadOutcome.cancelled) return;
    final l10n = context.l10n;
    final name = surahDisplayName(key.surah, arabic: isArabicLocale(context));
    final pending = ref
        .read(quranDownloadsProvider)
        .pendingCountFor(key.reciterKey);
    if (outcome == SurahDownloadOutcome.completed && pending > 0) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger.clearSnackBars();
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          outcome == SurahDownloadOutcome.completed
              ? l10n.surahDownloadCompleted(name)
              : l10n.surahDownloadFailed(name),
        ),
        backgroundColor:
            outcome == SurahDownloadOutcome.completed
                ? Colors.green
                : Colors.red,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
