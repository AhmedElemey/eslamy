import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/notifications/prayer_alert_preferences.dart';
import '../../../streaks/service/streak_database.dart' show formatDate;
import '../../models/prayer_status.dart';
import '../../service/prayer_log_database.dart';

const trackedPrayers = PrayerAlertPreferences.prayerNames;

class PrayerTrackerState {
  const PrayerTrackerState({this.log = const {}, this.extraQada = const {}});

  final Map<String, DayLog> log;
  final Map<String, int> extraQada;

  DayLog dayLog(DateTime date) => log[formatDate(date)] ?? const {};

  int settledCount(DateTime date) =>
      dayLog(date).values.where((s) => s.isSettled).length;

  /// How many of [prayer] are still to be made up.
  int owed(String prayer) =>
      (extraQada[prayer] ?? 0) +
      log.values.where((day) => day[prayer] == PrayerStatus.missed).length;

  int get totalOwed =>
      trackedPrayers.fold(0, (sum, prayer) => sum + owed(prayer));

  /// Days in a row up to [today] with all five prayers settled. Today only
  /// adds to it, since its prayers may still be ahead.
  int streak(DateTime today) {
    var streak = settledCount(today) == trackedPrayers.length ? 1 : 0;
    var day = DateTime(today.year, today.month, today.day - 1);
    while (settledCount(day) == trackedPrayers.length) {
      streak++;
      day = DateTime(day.year, day.month, day.day - 1);
    }
    return streak;
  }
}

class PrayerTrackerNotifier extends StateNotifier<PrayerTrackerState> {
  PrayerTrackerNotifier(this._db) : super(const PrayerTrackerState()) {
    reload();
  }

  final PrayerLogDatabase _db;

  Future<void> reload() async {
    final log = await _db.getLog();
    final extraQada = await _db.getExtraQada();
    if (mounted) state = PrayerTrackerState(log: log, extraQada: extraQada);
  }

  Future<void> setStatus(
    DateTime date,
    String prayer,
    PrayerStatus? status,
  ) async {
    await _db.setStatus(date, prayer, status);
    await reload();
  }

  Future<void> makeUpOne(String prayer) async {
    await _db.makeUpOne(prayer);
    await reload();
  }

  /// Adds [count] older missed prayers for each of [prayers].
  Future<void> addMissed(Iterable<String> prayers, int count) async {
    await _db.addExtraQada(prayers, count);
    await reload();
  }
}

final prayerTrackerProvider =
    StateNotifierProvider<PrayerTrackerNotifier, PrayerTrackerState>(
      (ref) => PrayerTrackerNotifier(PrayerLogDatabase()),
    );

/// The day whose prayers are being tracked at [now]. After midnight that is
/// still yesterday until [fajr], because Isha can be prayed until then.
DateTime trackingDay(DateTime now, DateTime? fajr) {
  final beforeFajr = fajr != null && now.isBefore(fajr);
  return DateTime(now.year, now.month, beforeFajr ? now.day - 1 : now.day);
}
