import 'package:flutter/material.dart';

import '../../../../core/localization/context_l10n_extension.dart';
import '../../../../core/localization/display_names.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../shared/widgets/glass_card.dart';
import '../../models/quran_models.dart';
import '../pages/quran_chapter_detail_page.dart';

/// One ayah in a list of ayahs from different surahs. Opens the mushaf on it.
class AyahResultTile extends StatelessWidget {
  const AyahResultTile({super.key, required this.ayah, this.trailing});

  final AyahWithSurah ayah;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final surahName = localizedChapterName(
      context: context,
      arabicName: ayah.surahArabicName,
      englishName: ayah.surahEnglishName,
    );
    return GlassCard(
      borderRadius: 16,
      onTap:
          () => Navigator.of(context).push(
            MaterialPageRoute(
              builder:
                  (_) => QuranChapterDetailPage(
                    chapterNumber: ayah.surahNumber,
                    chapterName: surahName,
                    startingAyah: ayah.numberInSurah,
                  ),
            ),
          ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  context.l10n.ayahReference(surahName, ayah.numberInSurah),
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.primaryOnBg(context),
                  ),
                ),
              ),
              if (trailing != null) trailing!,
            ],
          ),
          const SizedBox(height: 6),
          Text(
            ayah.text,
            textDirection: TextDirection.rtl,
            textAlign: TextAlign.right,
            style: AppTypography.ayah(context, size: 20),
          ),
        ],
      ),
    );
  }
}
