import 'package:flutter/material.dart';

import '../../../../core/localization/context_l10n_extension.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/glass_card.dart';
import '../../../../shared/widgets/number_seal.dart';
import '../../../quran/models/sheikh.dart';
import '../../../quran/presentation/pages/sheikhs_page.dart';
import '../../../quran/presentation/widgets/reciter_avatar.dart';
import '../../../quran/service/reciter_avatar_art.dart';

/// Opens the sheikhs page, with a few of their photos as a preview.
class SheikhsHomeCard extends StatelessWidget {
  const SheikhsHomeCard({super.key});

  static const double _photo = 40;
  static const double _step = 28;

  static final List<Sheikh> _preview =
      groupSheikhs()
          .where((s) => reciterPhotoAsset(s.avatarId) != null)
          .take(4)
          .toList();

  @override
  Widget build(BuildContext context) {
    final surface = AppColors.surface(context);
    return GlassCard(
      borderRadius: 16,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      onTap:
          () => Navigator.of(
            context,
          ).push(MaterialPageRoute(builder: (_) => const SheikhsPage())),
      child: Row(
        children: [
          Expanded(
            child: Text(
              context.l10n.sheikhsTitle,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColors.heading(context),
              ),
            ),
          ),
          SizedBox(
            width: _photo + _step * (_preview.length - 1),
            height: _photo,
            child: Stack(
              children: [
                for (final (i, sheikh) in _preview.indexed)
                  PositionedDirectional(
                    start: _step * i,
                    child: Container(
                      padding: const EdgeInsets.all(2),
                      decoration: BoxDecoration(
                        color: surface,
                        shape: BoxShape.circle,
                      ),
                      child: ReciterAvatar(
                        reciterId: sheikh.avatarId,
                        name: sheikh.name,
                        size: _photo - 4,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          Icon(chevronFor(context), color: AppColors.mutedText(context)),
        ],
      ),
    );
  }
}
