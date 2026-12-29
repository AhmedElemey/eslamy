import 'package:flutter/material.dart';

import '../../../../core/localization/context_l10n_extension.dart';
import '../../../../core/navigation/now_playing_navigation.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/glass_card.dart';
import '../../../../shared/widgets/number_seal.dart';
import '../pages/quran_radio_page.dart';

/// Opens the live radio from the home and More pages.
class QuranRadioCard extends StatelessWidget {
  const QuranRadioCard({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return GlassCard(
      borderRadius: 16,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      onTap:
          () => Navigator.of(context).push(
            MaterialPageRoute(
              settings: const RouteSettings(name: kQuranRadioRoute),
              builder: (_) => const QuranRadioPage(),
            ),
          ),
      child: ListTile(
        contentPadding: EdgeInsets.zero,
        leading: const IconSeal(icon: Icons.radio_rounded),
        title: Text(l10n.quranRadioTitle),
        subtitle: Text(
          l10n.quranRadioDescription,
          style: TextStyle(fontSize: 13, color: AppColors.mutedText(context)),
        ),
        trailing: Icon(
          chevronFor(context),
          color: AppColors.mutedText(context),
        ),
      ),
    );
  }
}
