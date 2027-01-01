import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart' show Share;
import '../../../../core/localization/context_l10n_extension.dart';
import '../../../../core/notifications/notification_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/app_background.dart';
import '../../../../shared/widgets/glass_card.dart';
import '../../../settings/presentation/controllers/language_providers.dart';
import '../../../settings/service/settings_database.dart';
import '../../service/backup_service.dart';

class BackupPage extends ConsumerStatefulWidget {
  const BackupPage({super.key});

  @override
  ConsumerState<BackupPage> createState() => _BackupPageState();
}

class _BackupPageState extends ConsumerState<BackupPage> {
  final _service = BackupService();
  bool _busy = false;

  Future<void> _run(Future<void> Function() action) async {
    setState(() => _busy = true);
    try {
      await action();
    } catch (error) {
      debugPrint('Backup failed: $error');
      if (!mounted) return;
      final l10n = context.l10n;
      _show(switch (error) {
        InvalidBackupException() => l10n.backupInvalidFile,
        BackupTooNewException() => l10n.backupTooNew,
        _ => l10n.backupFailed,
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _show(String message) =>
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(message)));

  static String _date(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  Future<void> _save() async {
    final backup = await _service.create();
    final dir = await getTemporaryDirectory();
    final file = File(
      '${dir.path}/eslamy-backup-${_date(backup.createdAt)}.json',
    );
    await file.writeAsString(backup.encode());
    await Share.shareXFiles([XFile(file.path, mimeType: 'application/json')]);
  }

  Future<void> _restore() async {
    // No type filter: file managers and Drive label .json files differently,
    // and Backup.parse rejects anything else.
    final file = await openFile();
    if (file == null) return;
    final Backup backup;
    try {
      backup = Backup.parse(utf8.decode(await file.readAsBytes()));
    } on FormatException {
      throw InvalidBackupException();
    }
    if (!mounted || !await _confirm(backup.createdAt)) return;

    await _service.restore(backup);
    await _rescheduleReminders();
    if (!mounted) return;
    _reloadApp();
    _show(context.l10n.backupRestored);
  }

  Future<bool> _confirm(DateTime createdAt) async {
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder:
          (context) => AlertDialog(
            title: Text(l10n.backupConfirmTitle),
            content: Text(l10n.backupConfirmBody(_date(createdAt))),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text(
                  MaterialLocalizations.of(context).cancelButtonLabel,
                ),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: Text(l10n.backupConfirmAction),
              ),
            ],
          ),
    );
    return confirmed ?? false;
  }

  /// The daily reminders live in the phone's alarms, not in the data. Prayer
  /// alerts are set again when the prayer times reload.
  Future<void> _rescheduleReminders() async {
    try {
      final settings = SettingsDatabase();
      final l10n = await loadStoredLocalizations();
      final werd = await settings.getWerdTime();
      if (werd != null) {
        await NotificationService().scheduleDaily(
          time: werd,
          title: l10n.notificationChannelDailyWerd,
          body: l10n.notificationChannelDailyWerdDescription,
        );
      }
      final review = await settings.getTimeValue('hifz_review_time');
      if (review != null) {
        await NotificationService().scheduleDaily(
          id: 1002,
          time: review,
          title: l10n.hifzReviewNotificationTitle,
          body: l10n.hifzReviewNotificationBody,
        );
      }
    } catch (error) {
      // The data is already restored; a reminder must not report a failure.
      debugPrint('Could not reschedule reminders: $error');
    }
  }

  /// Makes every loaded provider read the restored data.
  void _reloadApp() {
    final container = ProviderScope.containerOf(context, listen: false);
    for (final element in container.getAllProviderElements().toList()) {
      element.invalidateSelf();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      backgroundColor: Colors.transparent,
      extendBodyBehindAppBar: true,
      appBar: AppBar(title: Text(l10n.backupTitle)),
      body: AppBackground(
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              _card(
                title: l10n.backupSaveTitle,
                body: l10n.backupSaveBody,
                button: FilledButton.icon(
                  onPressed: _busy ? null : () => _run(_save),
                  icon: const Icon(Icons.save_alt_rounded),
                  label: Text(l10n.backupSaveAction),
                ),
              ),
              const SizedBox(height: 14),
              _card(
                title: l10n.backupRestoreTitle,
                body: l10n.backupRestoreBody,
                button: OutlinedButton.icon(
                  onPressed: _busy ? null : () => _run(_restore),
                  icon: const Icon(Icons.folder_open_rounded),
                  label: Text(l10n.backupRestoreAction),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _card({
    required String title,
    required String body,
    required Widget button,
  }) => GlassCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(title, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        Text(
          body,
          style: TextStyle(height: 1.5, color: AppColors.mutedText(context)),
        ),
        const SizedBox(height: 14),
        button,
      ],
    ),
  );
}
