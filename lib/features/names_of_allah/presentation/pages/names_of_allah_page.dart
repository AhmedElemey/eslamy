import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/localization/context_l10n_extension.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/arabic_search.dart';
import '../../../../shared/widgets/app_background.dart';
import '../../../../shared/widgets/glass_card.dart';
import '../../../../shared/widgets/number_seal.dart';
import '../../../quran/presentation/controllers/quran_providers.dart';
import '../../data/names_of_allah.dart';

class NamesOfAllahPage extends ConsumerStatefulWidget {
  const NamesOfAllahPage({super.key});

  @override
  ConsumerState<NamesOfAllahPage> createState() => _NamesOfAllahPageState();
}

class _NamesOfAllahPageState extends ConsumerState<NamesOfAllahPage> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    // Reserve room below the list for the global mini player.
    final miniPlayerActive =
        ref.watch(currentMediaItemProvider).valueOrNull != null;
    final query = foldForSearch(_query);
    final matches = [
      for (final (index, name) in namesOfAllah.indexed)
        if (foldForSearch(name.arabic).contains(query) ||
            foldForSearch(name.meaning(l10n.localeName)).contains(query))
          (index + 1, name),
    ];
    final muted = TextStyle(
      fontSize: 13,
      height: 1.5,
      color: AppColors.mutedText(context),
    );

    return Scaffold(
      backgroundColor: Colors.transparent,
      extendBodyBehindAppBar: true,
      appBar: AppBar(title: Text(l10n.namesOfAllahTitle)),
      body: AppBackground(
        child: SafeArea(
          child: CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                sliver: SliverList.list(
                  children: [
                    Text(
                      l10n.namesOfAllahHadith,
                      style: const TextStyle(fontSize: 15, height: 1.6),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      decoration: InputDecoration(
                        hintText: l10n.namesOfAllahSearchHint,
                        prefixIcon: const Icon(Icons.search),
                        border: const OutlineInputBorder(),
                        isDense: true,
                      ),
                      onChanged: (value) => setState(() => _query = value),
                    ),
                  ],
                ),
              ),
              if (matches.isEmpty)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      l10n.namesOfAllahNoResults,
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                sliver: SliverList.separated(
                  itemCount: matches.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, i) {
                    final (number, name) = matches[i];
                    return GlassCard(
                      borderRadius: 16,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      child: Row(
                        children: [
                          NumberSeal(label: '$number'),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  name.arabic,
                                  textDirection: TextDirection.rtl,
                                  style: AppTypography.naskh(
                                    size: 26,
                                    weight: FontWeight.w700,
                                    color: AppColors.ayahText(context),
                                    height: 1.6,
                                  ),
                                ),
                                Text(
                                  name.meaning(l10n.localeName),
                                  style: const TextStyle(
                                    fontSize: 15,
                                    height: 1.4,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
              SliverPadding(
                padding: EdgeInsets.fromLTRB(
                  16,
                  16,
                  16,
                  miniPlayerActive ? 190 : 24,
                ),
                sliver: SliverToBoxAdapter(
                  child: Text(l10n.namesOfAllahSourceNote, style: muted),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
