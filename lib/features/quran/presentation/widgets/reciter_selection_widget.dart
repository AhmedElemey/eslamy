import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/localization/context_l10n_extension.dart';
import '../../../../core/localization/display_names.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/arabic_search.dart';
import '../../../../shared/widgets/glass_card.dart';
import '../../../../shared/widgets/number_seal.dart';
import '../../data/surah_names.dart';
import '../../service/quran_audio_service.dart';
import '../../models/quran_models.dart';
import '../controllers/quran_providers.dart';
import 'reciter_avatar.dart';

/// Says that the chosen reciter has no recording of [surah].
void showSurahNotRecordedMessage(BuildContext context, int surah) {
  final name = surahDisplayName(surah, arabic: isArabicLocale(context));
  ScaffoldMessenger.of(context)
    ..clearSnackBars()
    ..showSnackBar(
      SnackBar(content: Text(context.l10n.surahNotRecordedByReciter(name))),
    );
}

class ReciterSelectionWidget extends ConsumerWidget {
  const ReciterSelectionWidget({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedReciter = ref.watch(selectedReciterProvider);
    final heading = AppColors.heading(context);
    final muted = AppColors.mutedText(context);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 0, vertical: 4),
      child: GlassCard(
        borderRadius: 16,
        onTap: () => _showReciterSelectionDialog(context, ref),
        child: Row(
          children: [
            selectedReciter == null
                ? const IconSeal(icon: Icons.record_voice_over)
                : ReciterAvatar(
                  reciterId: selectedReciter.id,
                  name: selectedReciter.name,
                ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.l10n.quranReciterLabel,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: muted,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    selectedReciter == null
                        ? context.l10n.selectReciterPlaceholder
                        : localizedReciterName(
                          context: context,
                          arabicName: selectedReciter.arabicName,
                          englishName: selectedReciter.name,
                        ),
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: heading,
                    ),
                  ),
                  if (selectedReciter != null && !isArabicLocale(context))
                    Text(
                      selectedReciter.arabicName,
                      style: TextStyle(fontSize: 12, color: muted),
                      textDirection: TextDirection.rtl,
                    ),
                ],
              ),
            ),
            Icon(Icons.expand_more_rounded, color: muted),
          ],
        ),
      ),
    );
  }

  void _showReciterSelectionDialog(BuildContext context, WidgetRef ref) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const ReciterSelectionDialog(),
    );
  }
}

class ReciterSelectionDialog extends ConsumerStatefulWidget {
  const ReciterSelectionDialog({super.key});

  @override
  ConsumerState<ReciterSelectionDialog> createState() =>
      _ReciterSelectionDialogState();
}

class _ReciterSelectionDialogState
    extends ConsumerState<ReciterSelectionDialog> {
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Reciter _toModel(Map<String, String> reciter) => Reciter(
    id: int.parse(reciter['id']!),
    name: reciter['englishName']!,
    arabicName: reciter['arabicName']!,
    relativePath: reciter['key']!,
  );

  /// The current reciter, then favorites, then everyone else.
  List<Map<String, String>> _ordered(
    List<Map<String, String>> all,
    String? selectedKey,
    List<String> favorites,
  ) {
    int rank(Map<String, String> r) {
      if (r['key'] == selectedKey) return 0;
      return favorites.contains(r['key']) ? 1 : 2;
    }

    return [for (var i = 0; i < 3; i++) ...all.where((r) => rank(r) == i)];
  }

  void _select(Reciter reciter) {
    final previous = ref.read(selectedReciterProvider);
    if (previous?.id != reciter.id) {
      ref.read(recentRecitersProvider.notifier).recordSwitch(previous, reciter);
      ref.read(selectedReciterProvider.notifier).setSelectedReciter(reciter);
      final loaded =
          ref
                  .read(currentMediaItemProvider)
                  .valueOrNull
                  ?.extras?['chapterNumber']
              as int?;
      if (loaded != null &&
          !QuranAudioService.hasSurah(reciter.relativePath, loaded)) {
        showSurahNotRecordedMessage(context, loaded);
      }
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final selectedReciter = ref.watch(selectedReciterProvider);
    final allReciters = QuranAudioService.getAllReciters();
    final favorites = ref.watch(favoriteRecitersProvider);
    final query = foldForSearch(_query);
    final filteredReciters =
        query.isEmpty
            ? _ordered(allReciters, selectedReciter?.relativePath, favorites)
            : allReciters
                .where(
                  (reciter) =>
                      foldForSearch(reciter['englishName']!).contains(query) ||
                      foldForSearch(reciter['arabicName']!).contains(query),
                )
                .toList();
    final recentReciters =
        query.isEmpty
            ? [
              for (final key in ref.watch(recentRecitersProvider))
                if (key != selectedReciter?.relativePath)
                  ...allReciters.where((r) => r['key'] == key),
            ]
            : const <Map<String, String>>[];
    final heading = AppColors.heading(context);
    final muted = AppColors.mutedText(context);

    return Container(
      height: MediaQuery.sizeOf(context).height * 0.75,
      // Keeps the last results reachable while the keyboard is open.
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      decoration: BoxDecoration(
        color: AppColors.surface(context),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        children: [
          Container(
            margin: const EdgeInsets.only(top: 8),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.hairline(context),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
            child: Row(
              children: [
                const IconSeal(icon: Icons.record_voice_over),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    context.l10n.chooseReciterTitle,
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: heading,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: Icon(Icons.close, color: muted),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
            child: TextField(
              controller: _searchController,
              onChanged: (v) => setState(() => _query = v),
              decoration: InputDecoration(
                hintText: context.l10n.searchReciterHint,
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon:
                    _query.isEmpty
                        ? null
                        : IconButton(
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () {
                            _searchController.clear();
                            setState(() => _query = '');
                          },
                        ),
              ),
            ),
          ),
          if (recentReciters.isNotEmpty) ...[
            _SectionLabel(context.l10n.recentRecitersLabel),
            SizedBox(
              height: 108,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                itemCount: recentReciters.length,
                itemBuilder:
                    (context, index) => _RecentReciterTile(
                      reciter: recentReciters[index],
                      onTap: () => _select(_toModel(recentReciters[index])),
                    ),
              ),
            ),
            _SectionLabel(context.l10n.allRecitersLabel),
          ],
          Expanded(
            child:
                filteredReciters.isEmpty
                    ? Center(
                      child: Text(
                        context.l10n.noRecitersFound,
                        style: TextStyle(color: muted, fontSize: 14),
                      ),
                    )
                    : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                      itemCount: filteredReciters.length,
                      itemBuilder: (context, index) {
                        final reciter = filteredReciters[index];
                        final reciterModel = _toModel(reciter);
                        final isSelected =
                            selectedReciter?.id == reciterModel.id;

                        return _ReciterTile(
                          reciter: reciter,
                          selected: isSelected,
                          favorite: favorites.contains(reciter['key']),
                          onToggleFavorite:
                              () => ref
                                  .read(favoriteRecitersProvider.notifier)
                                  .toggle(reciter['key']!),
                          onTap: () => _select(reciterModel),
                        );
                      },
                    ),
          ),
        ],
      ),
    );
  }
}

class _ReciterTile extends StatelessWidget {
  const _ReciterTile({
    required this.reciter,
    required this.selected,
    required this.favorite,
    required this.onToggleFavorite,
    required this.onTap,
  });

  final Map<String, String> reciter;
  final bool selected;
  final bool favorite;
  final VoidCallback onToggleFavorite;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final accent = AppColors.primaryOnBg(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Material(
        color: selected ? accent.withValues(alpha: 0.12) : Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color:
                          selected
                              ? AppColors.goldAccent(context)
                              : Colors.transparent,
                      width: 2,
                    ),
                  ),
                  child: ReciterAvatar(
                    reciterId: int.parse(reciter['id']!),
                    name: reciter['englishName']!,
                    size: 48,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        localizedReciterName(
                          context: context,
                          arabicName: reciter['arabicName']!,
                          englishName: reciter['englishName']!,
                        ),
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: selected ? accent : AppColors.heading(context),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        [
                          localizedReciterStyle(
                            context.l10n,
                            reciter['style']!,
                          ),
                          if (QuranAudioService.isPartial(reciter['key']))
                            context.l10n.reciterPartialSurahs(
                              QuranAudioService.surahsOf(reciter['key']).length,
                            ),
                        ].join(' · '),
                        style: TextStyle(
                          color: AppColors.mutedText(context),
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
                if (selected)
                  Icon(Icons.check_circle_rounded, color: accent, size: 24),
                IconButton(
                  onPressed: onToggleFavorite,
                  tooltip:
                      favorite
                          ? context.l10n.removeFavoriteReciterTooltip
                          : context.l10n.addFavoriteReciterTooltip,
                  icon: Icon(
                    favorite ? Icons.star_rounded : Icons.star_border_rounded,
                  ),
                  color:
                      favorite
                          ? AppColors.goldAccent(context)
                          : AppColors.mutedText(context),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: Text(
          text,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AppColors.mutedText(context),
          ),
        ),
      ),
    );
  }
}

class _RecentReciterTile extends StatelessWidget {
  const _RecentReciterTile({required this.reciter, required this.onTap});

  final Map<String, String> reciter;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(
        width: 84,
        child: Column(
          children: [
            ReciterAvatar(
              reciterId: int.parse(reciter['id']!),
              name: reciter['englishName']!,
              size: 56,
            ),
            const SizedBox(height: 6),
            Text(
              localizedReciterName(
                context: context,
                arabicName: reciter['arabicName']!,
                englishName: reciter['englishName']!,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11,
                height: 1.25,
                color: AppColors.heading(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
