import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/context_l10n_extension.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/glass_card.dart';
import '../../../../shared/widgets/number_seal.dart';
import '../../../../shared/widgets/ticking_builder.dart';
import '../../../prayer_times/presentation/controllers/prayer_times_providers.dart';
import '../../../prayer_times/presentation/widgets/prayer_name_localizer.dart';
import '../../models/prayer_status.dart';
import '../controllers/prayer_tracker_providers.dart';
import '../pages/prayer_tracker_page.dart';
import 'prayer_status_style.dart';

/// Today's five prayers as one-tap checks. The header opens the full tracker.
class PrayerTrackerCard extends ConsumerWidget {
  const PrayerTrackerCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final config = ref.watch(prayerTimesProvider.select((s) => s.config));
    final tracker = ref.watch(prayerTrackerProvider);
    if (config == null) return const SizedBox.shrink();

    return TickingBuilder(
      interval: const Duration(seconds: 30),
      builder: (context, now) {
        final l10n = context.l10n;
        final fajr = config.timesFor(now).alertTimes['Fajr'];
        final day = trackingDay(now, fajr);
        final times = config.timesFor(day).alertTimes;
        final log = tracker.dayLog(day);
        return GlassCard(
          padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
          child: Column(
            children: [
              Semantics(
                container: true,
                button: true,
                child: Material(
                  type: MaterialType.transparency,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => _openTracker(context),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 10,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              day.day == now.day
                                  ? l10n.prayerTrackerToday
                                  : l10n.prayerTrackerYesterday,
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: AppColors.heading(context),
                              ),
                            ),
                          ),
                          Text(
                            '${tracker.settledCount(day)} / ${trackedPrayers.length}',
                            textDirection: TextDirection.ltr,
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: AppColors.primaryOnBg(context),
                            ),
                          ),
                          Icon(
                            chevronFor(context),
                            color: AppColors.mutedText(context),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              Row(
                children: [
                  for (final prayer in trackedPrayers)
                    Expanded(
                      child: _PrayerCheck(
                        label: localizedPrayerName(l10n, prayer),
                        status: log[prayer],
                        onTap:
                            now.isBefore(times[prayer]!)
                                ? null
                                : () => _toggle(
                                  context,
                                  ref,
                                  day,
                                  prayer,
                                  log[prayer],
                                ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  void _openTracker(BuildContext context) {
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => const PrayerTrackerPage()));
  }

  /// A tap only switches between prayed and unmarked. Anything more specific
  /// was chosen on the full page, so it is changed there too.
  void _toggle(
    BuildContext context,
    WidgetRef ref,
    DateTime day,
    String prayer,
    PrayerStatus? current,
  ) {
    if (current != null && current != PrayerStatus.prayed) {
      _openTracker(context);
      return;
    }
    ref
        .read(prayerTrackerProvider.notifier)
        .setStatus(day, prayer, current == null ? PrayerStatus.prayed : null);
  }
}

class _PrayerCheck extends StatelessWidget {
  const _PrayerCheck({
    required this.label,
    required this.status,
    required this.onTap,
  });

  final String label;
  final PrayerStatus? status;

  /// Null while the prayer's time hasn't come.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final status = this.status;
    final color =
        status == null
            ? AppColors.mutedText(context)
            : prayerStatusColor(context, status);
    return Semantics(
      button: true,
      enabled: onTap != null,
      checked: status?.isSettled ?? false,
      label: label,
      value: status == null ? null : prayerStatusLabel(context.l10n, status),
      excludeSemantics: true,
      child: Opacity(
        opacity: onTap == null ? 0.45 : 1,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Column(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color:
                          status == null ? null : color.withValues(alpha: 0.16),
                      border: Border.all(color: color, width: 1.5),
                    ),
                    child:
                        status == null
                            ? null
                            : Icon(
                              prayerStatusIcon(status),
                              size: 20,
                              color: color,
                            ),
                  ),
                  const SizedBox(height: 6),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      label,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.heading(context),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
