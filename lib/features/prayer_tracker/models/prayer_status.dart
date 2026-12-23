/// What the user recorded for one prayer. A prayer with no record at all is
/// simply unmarked; it is never assumed to be missed.
///
/// The names are stored in the database, so don't rename them.
enum PrayerStatus {
  prayed,
  jamaah,

  /// Missed and still to be made up.
  missed,

  /// Missed, then made up later.
  madeUp,

  /// Not required that day (e.g. menstruation), so nothing to make up.
  excused;

  /// Whether the prayer needs nothing more from the user.
  bool get isSettled => this != missed;
}

/// Recorded prayers of one day, by prayer name.
typedef DayLog = Map<String, PrayerStatus>;
