/// How the user wants to be alerted when a prayer's time comes in.
enum PrayerAlertMode {
  /// Notification with the adhan recording.
  adhan,

  /// Notification with the device's normal notification sound.
  notification,

  /// No alert, and no reminder beforehand either.
  off,
}

/// Per-prayer alert modes plus the optional "prayer is approaching" reminder.
class PrayerAlertPreferences {
  const PrayerAlertPreferences({
    this.modes = const {},
    this.reminderMinutes = defaultReminderMinutes,
  });

  static const prayerNames = ['Fajr', 'Dhuhr', 'Asr', 'Maghrib', 'Isha'];
  static const defaultReminderMinutes = 1;

  /// Choices offered in the UI; 0 turns the reminder off.
  static const reminderOptions = [0, 1, 5, 10, 15, 30];

  /// Prayers missing here use [PrayerAlertMode.adhan], which is how every
  /// prayer behaved before this preference existed.
  final Map<String, PrayerAlertMode> modes;

  /// Minutes before each prayer to post the reminder, or 0 for none.
  final int reminderMinutes;

  PrayerAlertMode modeFor(String prayer) =>
      modes[prayer] ?? PrayerAlertMode.adhan;

  /// When to remind about [prayer] at [time], or null if it gets no reminder.
  DateTime? reminderTimeFor(String prayer, DateTime time) {
    if (reminderMinutes <= 0 || modeFor(prayer) == PrayerAlertMode.off) {
      return null;
    }
    return time.subtract(Duration(minutes: reminderMinutes));
  }

  PrayerAlertPreferences withMode(String prayer, PrayerAlertMode mode) =>
      PrayerAlertPreferences(
        modes: {...modes, prayer: mode},
        reminderMinutes: reminderMinutes,
      );

  PrayerAlertPreferences withReminderMinutes(int minutes) =>
      PrayerAlertPreferences(modes: modes, reminderMinutes: minutes);

  /// Storage form of [modes], e.g. `Fajr:adhan,Dhuhr:off`.
  String encodeModes() =>
      modes.entries.map((e) => '${e.key}:${e.value.name}').join(',');

  /// Unknown prayers or modes are dropped, so they fall back to the default.
  static Map<String, PrayerAlertMode> decodeModes(String? stored) {
    final result = <String, PrayerAlertMode>{};
    for (final entry in (stored ?? '').split(',')) {
      final parts = entry.split(':');
      if (parts.length != 2 || !prayerNames.contains(parts[0])) continue;
      final mode = PrayerAlertMode.values.asNameMap()[parts[1]];
      if (mode != null) result[parts[0]] = mode;
    }
    return result;
  }
}
