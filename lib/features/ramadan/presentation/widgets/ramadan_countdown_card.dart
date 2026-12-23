import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/context_l10n_extension.dart';
import '../../../../core/localization/display_names.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/number_seal.dart';
import '../../../../shared/widgets/ticking_builder.dart';
import '../../models/ramadan_schedule.dart';
import '../controllers/ramadan_providers.dart';
import '../pages/ramadan_page.dart';

/// Home screen entry to Ramadan mode, shown from a month before it starts
/// until it ends.
class RamadanHomeCard extends ConsumerWidget {
  const RamadanHomeCard({super.key});

  static const _daysAhead = 30;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final schedule = ref.watch(ramadanScheduleProvider);
    if (schedule == null ||
        schedule.daysUntilStart(DateTime.now()) > _daysAhead) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: RamadanCountdownCard(
        schedule: schedule,
        onTap:
            () => Navigator.of(
              context,
            ).push(MaterialPageRoute(builder: (_) => const RamadanPage())),
      ),
    );
  }
}

/// Counts down to the next imsak or iftar, or to the start of Ramadan.
class RamadanCountdownCard extends StatelessWidget {
  const RamadanCountdownCard({super.key, required this.schedule, this.onTap});

  final RamadanSchedule schedule;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(24);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: radius,
        onTap: onTap,
        child: Ink(
          padding: const EdgeInsets.fromLTRB(20, 16, 16, 18),
          decoration: BoxDecoration(
            borderRadius: radius,
            gradient: LinearGradient(colors: AppColors.heroGradient(context)),
          ),
          child: Row(
            children: [
              Expanded(
                child: TickingBuilder(
                  interval: const Duration(seconds: 1),
                  builder: _buildText,
                ),
              ),
              if (onTap != null)
                Icon(chevronFor(context), color: Colors.white70)
              else
                const Icon(
                  Icons.nightlight_round,
                  color: AppColors.gold,
                  size: 32,
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildText(BuildContext context, DateTime now) {
    final l10n = context.l10n;
    final today = schedule.dayOn(now);
    final next = schedule.nextMoment(now);

    final String label;
    final String headline;
    String? detail;
    if (next != null) {
      final isIftar = next.moment == RamadanMoment.iftar;
      label = isIftar ? l10n.ramadanUntilIftar : l10n.ramadanUntilImsak;
      headline = _clock(next.time.difference(now));
      detail = l10n.ramadanMomentAt(
        isIftar ? l10n.ramadanIftar : l10n.ramadanImsak,
        localizedClockTime(l10n, next.time),
      );
    } else if (today != null) {
      label = l10n.ramadanDayNumber(today.number);
      headline = l10n.ramadanFinished;
    } else {
      label = l10n.ramadanYearTitle(schedule.hijriYear);
      headline = l10n.ramadanDaysLeft(schedule.daysUntilStart(now));
      detail = localizedDayAndMonth(l10n, schedule.days.first.date);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: AppColors.gold,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          headline,
          // A running clock reads left to right in Arabic too.
          textDirection: next == null ? null : TextDirection.ltr,
          style: TextStyle(
            color: Colors.white,
            fontSize: next == null ? 22 : 34,
            fontWeight: FontWeight.w800,
            height: 1.2,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        if (detail != null)
          Text(detail, style: const TextStyle(color: Colors.white70)),
      ],
    );
  }

  static String _clock(Duration left) {
    // Rounded up, so it reaches 0:00:00 exactly at the moment itself.
    final seconds = (left.inMilliseconds / 1000).ceil();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${seconds ~/ 3600}:${two(seconds ~/ 60 % 60)}:${two(seconds % 60)}';
  }
}
