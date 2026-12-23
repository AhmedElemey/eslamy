import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/context_l10n_extension.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/app_background.dart';
import '../controllers/ayah_search_providers.dart';
import '../controllers/quran_providers.dart';
import '../widgets/ayah_result_tile.dart';

class AyahBookmarksPage extends StatelessWidget {
  const AyahBookmarksPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      extendBodyBehindAppBar: true,
      appBar: AppBar(title: Text(context.l10n.ayahBookmarksTitle)),
      body: const AppBackground(child: SafeArea(child: AyahBookmarksList())),
    );
  }
}

/// The bookmarked ayahs, also shown as a tab of the favorites page.
class AyahBookmarksList extends ConsumerWidget {
  const AyahBookmarksList({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final bookmarks = ref.watch(ayahBookmarksProvider);
    if (bookmarks.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Text(
            l10n.ayahBookmarksEmpty,
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.mutedText(context)),
          ),
        ),
      );
    }
    final text = ref.watch(quranTextProvider).valueOrNull;
    if (text == null) return const Center(child: CircularProgressIndicator());
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      itemCount: bookmarks.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (_, i) {
        final bookmark = bookmarks[i];
        return AyahResultTile(
          ayah: text.ayahAt(text.indexOf(bookmark.surah, bookmark.ayah)),
          trailing: AyahBookmarkButton(
            surah: bookmark.surah,
            ayah: bookmark.ayah,
          ),
        );
      },
    );
  }
}

class AyahBookmarkButton extends ConsumerWidget {
  const AyahBookmarkButton({
    super.key,
    required this.surah,
    required this.ayah,
  });

  final int surah;
  final int ayah;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final saved = ref.watch(
      ayahBookmarksProvider.select(
        (all) => all.any((b) => b.surah == surah && b.ayah == ayah),
      ),
    );
    return IconButton(
      icon: Icon(
        saved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
      ),
      color: saved ? AppColors.primaryOnBg(context) : null,
      tooltip:
          saved ? l10n.removeAyahBookmarkTooltip : l10n.addAyahBookmarkTooltip,
      onPressed: () async {
        final messenger = ScaffoldMessenger.of(context);
        final added = await ref
            .read(ayahBookmarksProvider.notifier)
            .toggle(surah, ayah);
        messenger
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(
                added ? l10n.ayahBookmarkAdded : l10n.ayahBookmarkRemoved,
              ),
              duration: const Duration(seconds: 2),
            ),
          );
      },
    );
  }
}
