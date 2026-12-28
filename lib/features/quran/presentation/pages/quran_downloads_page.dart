import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/context_l10n_extension.dart';
import '../../../../core/localization/display_names.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/app_background.dart';
import '../../../../shared/widgets/glass_card.dart';
import '../../../../shared/widgets/number_seal.dart';
import '../../data/surah_names.dart';
import '../../service/quran_audio_service.dart';
import '../../service/quran_download_service.dart';
import '../controllers/quran_downloads_providers.dart';
import '../controllers/quran_providers.dart';
import '../widgets/reciter_avatar.dart';
import '../widgets/reciter_selection_widget.dart';
import '../widgets/surah_download_button.dart';

/// Offline library: download surahs for the selected reciter (one by one
/// or all of them), see what is stored for every reciter, and free up space.
class QuranDownloadsPage extends ConsumerWidget {
  const QuranDownloadsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final reciter = ref.watch(selectedReciterProvider);
    final downloads = ref.watch(quranDownloadsProvider);
    final reciterKey = reciter?.relativePath;
    final arabic = isArabicLocale(context);
    final muted = AppColors.mutedText(context);

    final otherReciters =
        downloads.downloaded.keys.where((k) => k != reciterKey).toList()
          ..sort();

    return SurahDownloadOutcomeListener(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        extendBodyBehindAppBar: true,
        appBar: AppBar(title: Text(l10n.offlineDownloadsTitle)),
        body: AppBackground(
          child: SafeArea(
            child: CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  sliver: SliverList.list(
                    children: [
                      const ReciterSelectionWidget(),
                      const SizedBox(height: 8),
                      if (reciterKey != null)
                        _ReciterDownloadsCard(
                          reciterKey: reciterKey,
                          highlighted: true,
                        ),
                      for (final key in otherReciters) ...[
                        const SizedBox(height: 8),
                        _ReciterDownloadsCard(reciterKey: key),
                      ],
                      if (downloads.loaded && downloads.downloaded.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          child: Text(
                            l10n.offlineDownloadsEmpty,
                            textAlign: TextAlign.center,
                            style: TextStyle(color: muted),
                          ),
                        ),
                      if (reciter != null)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(4, 16, 4, 8),
                          child: Text(
                            l10n.downloadSurahsForReciterHint(
                              _reciterLabel(context, reciter.relativePath),
                            ),
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: AppColors.heading(context),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                if (reciterKey != null)
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                    sliver: SliverList.builder(
                      itemCount: QuranAudioService.surahsOf(reciterKey).length,
                      itemBuilder: (context, index) {
                        final surah =
                            QuranAudioService.surahsOf(reciterKey)[index];
                        final downloaded =
                            downloads.statusOf(reciterKey, surah) ==
                            SurahDownloadStatus.downloaded;
                        return ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 4,
                          ),
                          leading: NumberSeal(label: '$surah', size: 34),
                          title: Text(surahDisplayName(surah, arabic: arabic)),
                          subtitle:
                              arabic
                                  ? null
                                  : Text(
                                    kSurahArabicNames[surah - 1],
                                    textDirection: TextDirection.rtl,
                                    style: TextStyle(color: muted),
                                  ),
                          // A downloaded surah plays straight from here.
                          onTap:
                              downloaded
                                  ? () => ref
                                      .read(quranAudioHandlerProvider)
                                      .playSurah(surah, reciter: reciter)
                                  : null,
                          trailing: SurahDownloadButton(
                            reciterKey: reciterKey,
                            surah: surah,
                          ),
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// "Al Minshawi · Mujawwad" style label for a reciter key.
String _reciterLabel(BuildContext context, String reciterKey) {
  final info = _reciterInfo(reciterKey);
  if (info == null) return reciterKey;
  final name = localizedReciterName(
    context: context,
    arabicName: info['arabicName']!,
    englishName: info['englishName']!,
  );
  final style = localizedReciterStyle(context.l10n, info['style']!);
  return '$name · $style';
}

Map<String, String>? _reciterInfo(String reciterKey) {
  for (final r in QuranAudioService.getAllReciters()) {
    if (r['key'] == reciterKey) return r;
  }
  return null;
}

class _ReciterDownloadsCard extends ConsumerWidget {
  const _ReciterDownloadsCard({
    required this.reciterKey,
    this.highlighted = false,
  });

  final String reciterKey;

  /// The selected reciter's card also offers "download all".
  final bool highlighted;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final downloads = ref.watch(quranDownloadsProvider);
    final notifier = ref.read(quranDownloadsProvider.notifier);
    final count = downloads.downloaded[reciterKey]?.length ?? 0;
    final size = downloads.sizes[reciterKey] ?? 0;
    final pending = downloads.pendingCountFor(reciterKey);
    final info = _reciterInfo(reciterKey);
    final muted = AppColors.mutedText(context);

    return GlassCard(
      borderRadius: 16,
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              info == null
                  ? const IconSeal(icon: Icons.record_voice_over)
                  : ReciterAvatar(
                    reciterId: int.parse(info['id']!),
                    name: info['englishName']!,
                  ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _reciterLabel(context, reciterKey),
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AppColors.heading(context),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      l10n.offlineDownloadsSummary(count, formatBytes(size)),
                      style: TextStyle(color: muted, fontSize: 13),
                    ),
                    if (pending > 0)
                      Text(
                        l10n.downloadsPendingLabel(pending),
                        style: TextStyle(
                          color: AppColors.primaryOnBg(context),
                          fontSize: 13,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            alignment: WrapAlignment.end,
            children: [
              if (pending > 0)
                TextButton.icon(
                  icon: const Icon(Icons.stop_circle_outlined),
                  label: Text(l10n.cancelDownloadsAction),
                  onPressed: () => notifier.cancelAllFor(reciterKey),
                )
              else if (highlighted &&
                  count < QuranAudioService.surahsOf(reciterKey).length)
                FilledButton.icon(
                  icon: const Icon(Icons.download_rounded),
                  label: Text(l10n.downloadAllSurahsAction),
                  onPressed: () => _confirmDownloadAll(context, ref),
                ),
              if (count > 0)
                TextButton.icon(
                  icon: const Icon(Icons.delete_outline_rounded),
                  label: Text(l10n.deleteAllAction),
                  onPressed: () => _confirmDeleteAll(context, ref),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDownloadAll(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final ok = await showDialog<bool>(
      context: context,
      builder:
          (dialogContext) => AlertDialog(
            title: Text(l10n.downloadAllSurahsTitle),
            content: Text(
              l10n.downloadAllSurahsMessage(_reciterLabel(context, reciterKey)),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: Text(l10n.cancel),
              ),
              FilledButton(
                onPressed: () => Navigator.of(dialogContext).pop(true),
                child: Text(l10n.downloadAction),
              ),
            ],
          ),
    );
    if (ok != true) return;
    ref
        .read(quranDownloadsProvider.notifier)
        .enqueueAll(reciterKey, QuranAudioService.surahsOf(reciterKey));
  }

  Future<void> _confirmDeleteAll(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final ok = await showDialog<bool>(
      context: context,
      builder:
          (dialogContext) => AlertDialog(
            title: Text(l10n.deleteAllDownloadsTitle),
            content: Text(
              l10n.deleteAllDownloadsMessage(
                _reciterLabel(context, reciterKey),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: Text(l10n.cancel),
              ),
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(true),
                child: Text(l10n.deleteAllAction),
              ),
            ],
          ),
    );
    if (ok != true) return;
    await ref.read(quranDownloadsProvider.notifier).deleteReciter(reciterKey);
  }
}
