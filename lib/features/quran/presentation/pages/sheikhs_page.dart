import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/context_l10n_extension.dart';
import '../../../../core/localization/display_names.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/arabic_search.dart';
import '../../../../shared/widgets/app_background.dart';
import '../../../../shared/widgets/glass_card.dart';
import '../../models/sheikh.dart';
import '../controllers/quran_providers.dart';
import '../widgets/reciter_avatar.dart';
import 'sheikh_page.dart';

/// Every sheikh's photo and name, favorites first. Opens [SheikhPage].
class SheikhsPage extends ConsumerStatefulWidget {
  const SheikhsPage({super.key});

  @override
  ConsumerState<SheikhsPage> createState() => _SheikhsPageState();
}

class _SheikhsPageState extends ConsumerState<SheikhsPage> {
  final _searchController = TextEditingController();
  final List<Sheikh> _sheikhs = groupSheikhs();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final favorites = ref.watch(favoriteRecitersProvider);
    final query = foldForSearch(_query);
    final matching = _sheikhs.where(
      (s) =>
          query.isEmpty ||
          foldForSearch(s.name).contains(query) ||
          foldForSearch(s.arabicName).contains(query),
    );
    final sheikhs = [
      ...matching.where((s) => s.isFavorite(favorites)),
      ...matching.where((s) => !s.isFavorite(favorites)),
    ];
    // Room for larger system text under the photo.
    final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;

    return Scaffold(
      backgroundColor: Colors.transparent,
      extendBodyBehindAppBar: true,
      appBar: AppBar(title: Text(l10n.sheikhsTitle)),
      body: AppBackground(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: TextField(
                  controller: _searchController,
                  onChanged: (v) => setState(() => _query = v),
                  decoration: InputDecoration(
                    hintText: l10n.searchReciterHint,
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
              Expanded(
                child:
                    sheikhs.isEmpty
                        ? Center(
                          child: Text(
                            l10n.noRecitersFound,
                            style: TextStyle(
                              color: AppColors.mutedText(context),
                            ),
                          ),
                        )
                        : GridView.builder(
                          // The bottom padding keeps the last row clear of
                          // the mini player.
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 144),
                          gridDelegate:
                              SliverGridDelegateWithMaxCrossAxisExtent(
                                maxCrossAxisExtent: 190,
                                mainAxisExtent: 128 + 76 * textScale,
                                crossAxisSpacing: 12,
                                mainAxisSpacing: 12,
                              ),
                          itemCount: sheikhs.length,
                          itemBuilder:
                              (_, i) => _SheikhTile(
                                sheikh: sheikhs[i],
                                favorite: sheikhs[i].isFavorite(favorites),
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

class _SheikhTile extends StatelessWidget {
  const _SheikhTile({required this.sheikh, required this.favorite});

  final Sheikh sheikh;
  final bool favorite;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        GlassCard(
          padding: const EdgeInsets.fromLTRB(8, 14, 8, 8),
          onTap:
              () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => SheikhPage(sheikh: sheikh)),
              ),
          child: Column(
            children: [
              SheikhPhoto(sheikh: sheikh, size: 96),
              const SizedBox(height: 10),
              Text(
                localizedReciterName(
                  context: context,
                  arabicName: sheikh.arabicName,
                  englishName: sheikh.name,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 15,
                  height: 1.25,
                  fontWeight: FontWeight.w700,
                  color: AppColors.heading(context),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                context.l10n.sheikhRecordingsCount(sheikh.recordings.length),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  color: AppColors.mutedText(context),
                ),
              ),
            ],
          ),
        ),
        if (favorite)
          PositionedDirectional(
            top: 8,
            end: 8,
            child: Icon(
              Icons.star_rounded,
              size: 20,
              color: AppColors.goldAccent(context),
            ),
          ),
      ],
    );
  }
}

/// A sheikh's photo (or initials) in a gold ring.
class SheikhPhoto extends StatelessWidget {
  const SheikhPhoto({super.key, required this.sheikh, required this.size});

  final Sheikh sheikh;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.goldAccent(context), width: 2),
      ),
      child: ReciterAvatar(
        reciterId: sheikh.avatarId,
        // Only used for the initials shown when there is no photo.
        name: isArabicLocale(context) ? sheikh.arabicName : sheikh.name,
        size: size - 10,
      ),
    );
  }
}
