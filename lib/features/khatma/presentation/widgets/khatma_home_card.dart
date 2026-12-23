import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/context_l10n_extension.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/glass_card.dart';
import '../../../../shared/widgets/number_seal.dart';
import '../../models/khatma.dart';
import '../controllers/khatma_providers.dart';
import '../pages/khatma_page.dart';

/// Today's part of the khatma on the home screen, or an invitation to start.
class KhatmaHomeCard extends ConsumerWidget {
  const KhatmaHomeCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final latest = ref.watch(khatmaProvider).current?.on(DateTime.now());
    final khatma = latest == null || latest.isFinished ? null : latest;

    return GlassCard(
      borderRadius: 16,
      padding: const EdgeInsets.all(12),
      onTap:
          () => Navigator.of(
            context,
          ).push(MaterialPageRoute(builder: (_) => const KhatmaPage())),
      child: Row(
        children: [
          const IconSeal(icon: Icons.auto_stories_outlined),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  khatma == null
                      ? l10n.khatmaTitle
                      : khatma.isTodayDone
                      ? l10n.khatmaTodayDone
                      : l10n.khatmaTodayTitle,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.heading(context),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  khatma == null
                      ? l10n.khatmaHomeEmpty
                      : khatma.isTodayDone
                      ? l10n.khatmaProgress(khatma.pagesDone, Khatma.totalPages)
                      : l10n.khatmaPageRange(
                        khatma.nextPage,
                        khatma.todayLastPage,
                      ),
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.mutedText(context),
                  ),
                ),
              ],
            ),
          ),
          Icon(chevronFor(context), color: AppColors.mutedText(context)),
        ],
      ),
    );
  }
}
