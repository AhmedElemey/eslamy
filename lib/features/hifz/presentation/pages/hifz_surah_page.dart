import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/context_l10n_extension.dart';
import '../../../../core/localization/display_names.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../shared/widgets/app_background.dart';
import '../../../../shared/widgets/number_input_dialog.dart';
import '../../../quran/models/quran_models.dart';
import '../../../quran/presentation/controllers/quran_providers.dart';
import '../controllers/hifz_providers.dart';

/// Marks which ayahs of one surah are memorized.
class HifzSurahPage extends ConsumerWidget {
  const HifzSurahPage({super.key, required this.surah});

  final QuranChapter surah;

  void _toggle(WidgetRef ref, int ayah) {
    final memorized = {...ref.read(hifzProvider).ayahsOf(surah.number)};
    if (!memorized.remove(ayah)) memorized.add(ayah);
    ref.read(hifzProvider.notifier).setAyahs(surah.number, memorized);
  }

  Future<void> _addRange(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final last = surah.numberOfAyahs;
    final memorized = ref.read(hifzProvider).ayahsOf(surah.number);
    var next = 1;
    while (next < last && memorized.contains(next)) {
      next++;
    }
    final from = await showNumberInputDialog(
      context,
      title: l10n.fromAyahFieldLabel,
      min: 1,
      max: last,
      initial: next,
    );
    if (from == null || !context.mounted) return;
    final to = await showNumberInputDialog(
      context,
      title: l10n.toAyahFieldLabel,
      min: from,
      max: last,
    );
    if (to == null) return;
    await ref.read(hifzProvider.notifier).setAyahs(surah.number, {
      ...ref.read(hifzProvider).ayahsOf(surah.number),
      for (var i = from; i <= to; i++) i,
    });
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final memorized = ref.watch(hifzProvider).ayahsOf(surah.number);
    final text = ref.watch(quranTextProvider).valueOrNull;
    final ayahs = text?.ayahsOf(surah.number);

    return Scaffold(
      backgroundColor: Colors.transparent,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: Text(
          localizedChapterName(
            context: context,
            arabicName: surah.name,
            englishName: surah.englishName,
          ),
        ),
      ),
      body: AppBackground(
        child: SafeArea(
          child:
              ayahs == null
                  ? const Center(child: CircularProgressIndicator())
                  : Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              l10n.hifzSurahAyahs(
                                memorized.length,
                                surah.numberOfAyahs,
                              ),
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 8),
                            OutlinedButton.icon(
                              onPressed: () => _addRange(context, ref),
                              icon: const Icon(Icons.playlist_add_check),
                              label: Text(l10n.hifzSelectRange),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: ListView.separated(
                          padding: const EdgeInsets.only(bottom: 24),
                          itemCount: ayahs.length,
                          separatorBuilder:
                              (_, _) => Divider(
                                height: 1,
                                color: AppColors.hairline(context),
                              ),
                          itemBuilder: (context, index) {
                            final ayah = ayahs[index];
                            final number = ayah.numberInSurah;
                            return CheckboxListTile(
                              value: memorized.contains(number),
                              onChanged: (_) => _toggle(ref, number),
                              activeColor: AppColors.primary,
                              controlAffinity: ListTileControlAffinity.leading,
                              secondary: Text('$number'),
                              title: Text(
                                ayah.text,
                                textDirection: TextDirection.rtl,
                                textAlign: TextAlign.right,
                                style: AppTypography.ayah(context, size: 20),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
        ),
      ),
    );
  }
}
