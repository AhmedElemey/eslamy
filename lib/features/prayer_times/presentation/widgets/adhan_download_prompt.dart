import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/context_l10n_extension.dart';
import '../../../../core/notifications/adhan_downloads.dart';
import '../../../../core/notifications/notification_service.dart';
import '../../../settings/service/settings_database.dart';
import '../controllers/prayer_times_providers.dart';

/// Invisible widget that offers, once, to download every caller's adhan: on
/// the first open, after the user allowed notifications. Whatever a yes could
/// not download is tried again the next time the app opens.
class AdhanDownloadPrompt extends ConsumerStatefulWidget {
  const AdhanDownloadPrompt({super.key});

  @override
  ConsumerState<AdhanDownloadPrompt> createState() =>
      _AdhanDownloadPromptState();
}

class _AdhanDownloadPromptState extends ConsumerState<AdhanDownloadPrompt> {
  @override
  void initState() {
    super.initState();
    // iOS has a single adhan, which comes with the app.
    if (defaultTargetPlatform == TargetPlatform.android) unawaited(_run());
  }

  Future<void> _run() async {
    await ref.read(prayerTimesProvider.notifier).permissionsAsked;
    var accepted = await SettingsDatabase().getAdhanDownloadsAccepted();
    if (accepted == null) {
      if (!await NotificationService().areNotificationsEnabled()) return;
      // With another page or dialog on top, it waits for the next open.
      if (!mounted || !(ModalRoute.of(context)?.isCurrent ?? false)) return;
      accepted = await _ask();
      if (accepted == null) return;
      await SettingsDatabase().setAdhanDownloadsAccepted(accepted);
    }
    if (accepted) await AdhanDownloads.ensureAll();
  }

  Future<bool?> _ask() => showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (context) {
      final l10n = context.l10n;
      return AlertDialog(
        title: Text(l10n.adhanDownloadPromptTitle),
        content: Text(
          l10n.adhanDownloadPromptBody(AdhanDownloads.totalMegabytes),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.overlayPermissionNotNow),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.adhanDownloadPromptAccept),
          ),
        ],
      );
    },
  );

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
