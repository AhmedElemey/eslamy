import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import '../controllers/language_providers.dart';
import '../controllers/settings_providers.dart';
import '../controllers/theme_mode_providers.dart';
import '../../service/settings_database.dart';
import 'widget_customization_page.dart';
import '../../../../core/localization/context_l10n_extension.dart';
import '../../../../core/localization/error_localizer.dart';
import '../../../../core/notifications/notification_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../backup/presentation/pages/backup_page.dart';
import '../../../prayer_times/presentation/pages/prayer_notifications_page.dart';
import '../../../../shared/widgets/app_background.dart';
import '../../../../shared/widgets/glass_card.dart';
import '../../../../shared/widgets/number_seal.dart';

/// Google Play requires the privacy policy to be reachable from inside the app
/// as well as from the store page. Both use this address.
final privacyPolicyUri = Uri.parse(
  'https://github.com/AhmedElemey/eslamy/blob/main/PRIVACY.md',
);

/// Icon-badge + title used at the top of every settings card, matching the
/// icon-in-rounded-box language used in the drawer and quick-access tiles.
class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.icon, required this.title});

  final IconData icon;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 32,
          height: 32,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: AppColors.primary, size: 17),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(title, style: Theme.of(context).textTheme.titleMedium),
        ),
      ],
    );
  }
}

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textSize = ref.watch(textSizeProvider);
    final themeModeAsync = ref.watch(themeModeProvider);
    final languageAsync = ref.watch(languageProvider);
    final theme = Theme.of(context);
    final l10n = context.l10n;

    return Scaffold(
      backgroundColor: Colors.transparent,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 30,
              height: 30,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppColors.primaryDeep, AppColors.primary],
                ),
                borderRadius: BorderRadius.circular(9),
              ),
              child: const Icon(Icons.mosque, color: Colors.white, size: 16),
            ),
            const SizedBox(width: 10),
            Text(l10n.settingsTitle),
          ],
        ),
      ),
      body: AppBackground(
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            children: [
              GlassCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _SectionHeader(
                      icon: Icons.brightness_6_outlined,
                      title: l10n.sectionAppearance,
                    ),
                    const SizedBox(height: 12),
                    themeModeAsync.when(
                      data:
                          (mode) => SegmentedButton<ThemeMode>(
                            segments: [
                              ButtonSegment(
                                value: ThemeMode.light,
                                label: Text(l10n.themeLight),
                              ),
                              ButtonSegment(
                                value: ThemeMode.dark,
                                label: Text(l10n.themeDark),
                              ),
                              ButtonSegment(
                                value: ThemeMode.system,
                                label: Text(l10n.themeSystem),
                              ),
                            ],
                            selected: {mode},
                            onSelectionChanged: (selection) {
                              ref
                                  .read(themeModeProvider.notifier)
                                  .setThemeMode(selection.first);
                            },
                          ),
                      loading: () => const CircularProgressIndicator(),
                      error:
                          (e, _) => Text(
                            l10n.genericErrorWithMessage(
                              localizedError(l10n, e),
                            ),
                          ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              GlassCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _SectionHeader(
                      icon: Icons.translate_rounded,
                      title: l10n.sectionLanguage,
                    ),
                    const SizedBox(height: 12),
                    languageAsync.when(
                      data:
                          (language) => SegmentedButton<AppLanguage>(
                            // The check mark squeezed the names onto two lines.
                            showSelectedIcon: false,
                            segments: [
                              ButtonSegment(
                                value: AppLanguage.english,
                                label: Text(l10n.languageEnglish),
                              ),
                              ButtonSegment(
                                value: AppLanguage.arabic,
                                label: Text(l10n.languageArabic),
                              ),
                              ButtonSegment(
                                value: AppLanguage.italian,
                                label: Text(l10n.languageItalian),
                              ),
                            ],
                            selected: {language},
                            onSelectionChanged: (selection) {
                              ref
                                  .read(languageProvider.notifier)
                                  .setLanguage(selection.first);
                            },
                          ),
                      loading: () => const CircularProgressIndicator(),
                      error:
                          (e, _) => Text(
                            l10n.genericErrorWithMessage(
                              localizedError(l10n, e),
                            ),
                          ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              GlassCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _SectionHeader(
                      icon: Icons.format_size_rounded,
                      title: l10n.sectionTextSize,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      l10n.textSizeDescription,
                      style: theme.textTheme.bodySmall,
                    ),
                    const SizedBox(height: 8),
                    textSize.when(
                      data: (current) {
                        const options = [0, 4, 8, 10];
                        final currentIndex = options
                            .indexOf(current)
                            .clamp(0, options.length - 1);
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Slider(
                              value: currentIndex.toDouble(),
                              min: 0,
                              max: (options.length - 1).toDouble(),
                              divisions: options.length - 1,
                              label: options[currentIndex].toString(),
                              onChanged: (v) {
                                final idx = v.round().clamp(
                                  0,
                                  options.length - 1,
                                );
                                final delta = options[idx];
                                ref
                                    .read(textSizeProvider.notifier)
                                    .setTextSize(delta);
                              },
                            ),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children:
                                  options
                                      .map((e) => Text(e.toString()))
                                      .toList(),
                            ),
                          ],
                        );
                      },
                      loading: () => const CircularProgressIndicator(),
                      error:
                          (e, _) => Text(
                            l10n.genericErrorWithMessage(
                              localizedError(l10n, e),
                            ),
                          ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              GlassCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _SectionHeader(
                      icon: Icons.auto_stories_outlined,
                      title: l10n.sectionDailyWerdTime,
                    ),
                    const SizedBox(height: 8),
                    // Rebuilt after a pick, so the button shows the new time.
                    StatefulBuilder(
                      builder:
                          (context, rebuild) => FutureBuilder<TimeOfDay?>(
                            future: SettingsDatabase().getWerdTime(),
                            builder: (context, snap) {
                              final current = snap.data;
                              Future<void> schedule(
                                TimeOfDay time,
                                String message,
                              ) async {
                                try {
                                  await NotificationService()
                                      .requestPermissions();
                                } catch (_) {
                                  // Best-effort — still try to schedule below.
                                }
                                await NotificationService().scheduleDaily(
                                  time: time,
                                  title: l10n.notificationChannelDailyWerd,
                                  body:
                                      l10n.notificationChannelDailyWerdDescription,
                                );
                                if (!context.mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text(message)),
                                );
                              }

                              Future<void> pick() async {
                                final picked = await showTimePicker(
                                  context: context,
                                  initialTime: current ?? TimeOfDay.now(),
                                );
                                if (picked == null) return;
                                await SettingsDatabase().setWerdTime(picked);
                                if (context.mounted) rebuild(() {});
                                await schedule(
                                  picked,
                                  l10n.werdTimeSavedAndScheduled,
                                );
                              }

                              return Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  OutlinedButton(
                                    onPressed: pick,
                                    child: Text(
                                      current != null
                                          ? '${current.hour.toString().padLeft(2, '0')}:${current.minute.toString().padLeft(2, '0')}'
                                          : l10n.pickTime,
                                    ),
                                  ),
                                  FilledButton(
                                    // With no time chosen yet there is nothing to
                                    // schedule: ask for it.
                                    onPressed:
                                        current == null
                                            ? pick
                                            : () => schedule(
                                              current,
                                              l10n.reminderScheduled,
                                            ),
                                    child: Text(l10n.scheduleButton),
                                  ),
                                  OutlinedButton(
                                    onPressed: () async {
                                      try {
                                        await NotificationService()
                                            .requestPermissions();
                                      } catch (_) {
                                        // Best-effort — still check/show below.
                                      }
                                      final enabled =
                                          await NotificationService()
                                              .areNotificationsEnabled();
                                      if (!enabled) {
                                        if (!context.mounted) return;
                                        ScaffoldMessenger.of(
                                          context,
                                        ).showSnackBar(
                                          SnackBar(
                                            content: Text(
                                              l10n.notificationsDisabledMessage,
                                            ),
                                          ),
                                        );
                                        return;
                                      }
                                      await NotificationService().showNow(
                                        title: l10n.testNotificationTitle,
                                        body: l10n.testNotificationBody,
                                      );
                                    },
                                    child: Text(l10n.testNowButton),
                                  ),
                                ],
                              );
                            },
                          ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              GlassCard(
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const PrayerNotificationsPage(),
                    ),
                  );
                },
                child: Row(
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.mosque,
                        color: AppColors.primary,
                        size: 17,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.prayerNotificationsTitle,
                            style: theme.textTheme.titleMedium,
                          ),
                          Text(
                            l10n.prayerNotificationsDescription,
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      chevronFor(context),
                      color: AppColors.mutedText(context),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              GlassCard(
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const WidgetCustomizationPage(),
                    ),
                  );
                },
                child: Row(
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.widgets_outlined,
                        color: AppColors.primary,
                        size: 17,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.sectionHomeWidget,
                            style: theme.textTheme.titleMedium,
                          ),
                          Text(
                            l10n.homeWidgetDescription,
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      chevronFor(context),
                      color: AppColors.mutedText(context),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              GlassCard(
                onTap: () {
                  Navigator.of(
                    context,
                  ).push(MaterialPageRoute(builder: (_) => const BackupPage()));
                },
                child: Row(
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.settings_backup_restore_rounded,
                        color: AppColors.primary,
                        size: 17,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.backupTitle,
                            style: theme.textTheme.titleMedium,
                          ),
                          Text(
                            l10n.backupSettingsDescription,
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      chevronFor(context),
                      color: AppColors.mutedText(context),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              GlassCard(
                onTap:
                    () => launchUrl(
                      privacyPolicyUri,
                      mode: LaunchMode.externalApplication,
                    ),
                child: Row(
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.privacy_tip_outlined,
                        color: AppColors.primary,
                        size: 17,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.privacyPolicyTitle,
                            style: theme.textTheme.titleMedium,
                          ),
                          Text(
                            l10n.privacyPolicyDescription,
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      chevronFor(context),
                      color: AppColors.mutedText(context),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Text(
                l10n.quranTextCredit,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
