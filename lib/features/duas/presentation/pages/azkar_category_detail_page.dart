import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';
import '../../../../core/localization/context_l10n_extension.dart';
import '../../../../core/localization/display_names.dart';
import '../../../../core/localization/error_localizer.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../shared/widgets/app_background.dart';
import '../../../../shared/widgets/glass_card.dart';
import '../../../../shared/widgets/list_error_view.dart';
import '../../../quran/presentation/controllers/quran_providers.dart';
import '../../data/models/azkar_models.dart';
import '../../l10n/azkar_strings.dart';
import '../controllers/azkar_providers.dart';

class AzkarCategoryDetailPage extends ConsumerWidget {
  const AzkarCategoryDetailPage({super.key, required this.category});

  final AzkarCategory category;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final itemsAsync = ref.watch(azkarItemsProvider(category.id));
    // Reserve room below the list for the global mini player when something
    // is loaded, so it doesn't clip the last item.
    final miniPlayerActive =
        ref.watch(currentMediaItemProvider).valueOrNull != null;

    return Scaffold(
      backgroundColor: Colors.transparent,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: Text(
          localizedAzkarCategoryName(context.l10n, category.id, category.name),
        ),
      ),
      body: AppBackground(
        child: SafeArea(
          child: itemsAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error:
                (e, _) => ListErrorView(
                  message: context.l10n.couldNotLoadSectionWithError(
                    localizedError(context.l10n, e),
                  ),
                  onRetry:
                      () => ref.invalidate(azkarItemsProvider(category.id)),
                ),
            data:
                (items) => ListView.separated(
                  padding: EdgeInsets.fromLTRB(
                    16,
                    16,
                    16,
                    miniPlayerActive ? 190 : 16,
                  ),
                  itemCount: items.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (context, i) => _AzkarItemCard(item: items[i]),
                ),
          ),
        ),
      ),
    );
  }
}

class _AzkarItemCard extends StatefulWidget {
  const _AzkarItemCard({required this.item});

  final AzkarItem item;

  @override
  State<_AzkarItemCard> createState() => _AzkarItemCardState();
}

class _AzkarItemCardState extends State<_AzkarItemCard> {
  int _done = 0;

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final title = localizedAzkarTitle(context.l10n, item);
    // The translations are English, out of place in the Arabic app.
    final translation = context.l10n.localeName == 'ar' ? '' : item.translation;
    final target = item.repeat;
    final complete = _done >= target;

    return GlassCard(
      borderRadius: 18,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title.isNotEmpty)
            Text(
              title,
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
          if (title.isNotEmpty) const SizedBox(height: 8),
          Text(
            item.arabic,
            textDirection: TextDirection.rtl,
            style: AppTypography.naskh(
              size: 22,
              weight: FontWeight.w600,
              color: AppColors.ayahText(context),
              height: 1.8,
            ),
          ),
          if (translation.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              translation,
              textDirection: TextDirection.ltr,
              style: TextStyle(
                color: AppColors.mutedText(context),
                fontSize: 15,
                height: 1.5,
              ),
            ),
          ],
          if (item.source.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              localizedAzkarSource(context.l10n, item),
              style: TextStyle(
                fontSize: 12,
                color: AppColors.mutedText(context),
              ),
            ),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              if (target > 1)
                Expanded(
                  child: FilledButton(
                    onPressed:
                        complete
                            ? null
                            : () {
                              HapticFeedback.lightImpact();
                              setState(() => _done++);
                            },
                    style: FilledButton.styleFrom(
                      backgroundColor:
                          complete ? AppColors.success : AppColors.primary,
                    ),
                    child: Text(
                      '$_done / $target',
                      textDirection: TextDirection.ltr,
                    ),
                  ),
                )
              else
                const Spacer(),
              IconButton(
                icon: Icon(
                  Icons.share_outlined,
                  size: 20,
                  color: AppColors.mutedText(context),
                ),
                onPressed:
                    () => Share.share(
                      [
                        item.arabic,
                        if (translation.isNotEmpty) translation,
                      ].join('\n\n'),
                    ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
