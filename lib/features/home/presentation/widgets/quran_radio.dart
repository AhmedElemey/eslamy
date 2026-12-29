import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/localization/context_l10n_extension.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/glass_card.dart';
import '../../../../shared/widgets/number_seal.dart';
import '../../../quran/presentation/controllers/quran_providers.dart';

/// The official live page of the Holy Quran Radio from Cairo. The broadcast
/// belongs to the National Media Authority, so it plays on their own page and
/// not in the app's player.
final Uri quranRadioUri = Uri.parse('https://www.maspero.eg/stream/7');

/// Opens [quranRadioUri] in the browser, where it keeps playing after leaving
/// the app. Pauses the app's own recitation so the two don't overlap.
Future<void> openQuranRadio(BuildContext context, WidgetRef ref) async {
  final messenger = ScaffoldMessenger.of(context);
  final failure = context.l10n.quranRadioCouldNotOpen;
  final handler = ref.read(quranAudioHandlerProvider);
  var opened = false;
  try {
    if (handler.player.playing) await handler.pause();
    opened = await launchUrl(
      quranRadioUri,
      mode: LaunchMode.externalApplication,
    );
  } catch (e) {
    debugPrint('Could not open the Quran radio: $e');
  }
  if (!opened) messenger.showSnackBar(SnackBar(content: Text(failure)));
}

/// Opens the live radio from the home and More pages.
class QuranRadioCard extends ConsumerWidget {
  const QuranRadioCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    return GlassCard(
      borderRadius: 16,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      onTap: () => openQuranRadio(context, ref),
      child: ListTile(
        contentPadding: EdgeInsets.zero,
        leading: const IconSeal(icon: Icons.radio_rounded),
        title: Text(l10n.quranRadioTitle),
        subtitle: Text(
          l10n.quranRadioDescription,
          style: TextStyle(fontSize: 13, color: AppColors.mutedText(context)),
        ),
        trailing: Icon(
          Icons.open_in_new_rounded,
          size: 20,
          color: AppColors.mutedText(context),
        ),
      ),
    );
  }
}
