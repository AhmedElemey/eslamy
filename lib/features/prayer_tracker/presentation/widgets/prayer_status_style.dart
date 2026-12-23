import 'package:flutter/material.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../models/prayer_status.dart';

String prayerStatusLabel(AppLocalizations l10n, PrayerStatus status) =>
    switch (status) {
      PrayerStatus.prayed => l10n.prayerStatusPrayed,
      PrayerStatus.jamaah => l10n.prayerStatusJamaah,
      PrayerStatus.missed => l10n.prayerStatusMissed,
      PrayerStatus.madeUp => l10n.prayerStatusMadeUp,
      PrayerStatus.excused => l10n.prayerStatusExcused,
    };

IconData prayerStatusIcon(PrayerStatus status) => switch (status) {
  PrayerStatus.prayed => Icons.check_rounded,
  PrayerStatus.jamaah => Icons.groups_rounded,
  PrayerStatus.missed => Icons.priority_high_rounded,
  PrayerStatus.madeUp => Icons.restore_rounded,
  PrayerStatus.excused => Icons.remove_rounded,
};

Color prayerStatusColor(BuildContext context, PrayerStatus status) =>
    switch (status) {
      PrayerStatus.missed => AppColors.goldAccent(context),
      PrayerStatus.excused => AppColors.mutedText(context),
      _ => AppColors.primaryOnBg(context),
    };
