import 'adhan_sound.dart';

/// How the user wants to be alerted when a prayer's time comes in.
enum PrayerAlertMode {
  /// Notification with the adhan recording.
  adhan,

  /// Notification with the device's normal notification sound.
  notification,

  /// No alert, and no reminder beforehand either.
  off,
}

/// Per-prayer alert modes and adhan sounds, plus the optional "prayer is approaching" reminder.
class PrayerAlertPreferences {
  const PrayerAlertPreferences({
    this.modes = const {},
    this.reminderMinutes = defaultReminderMinutes,
    this.sound = const AdhanSound(),
    this.prayerSounds = const {},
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

  /// The adhan for every prayer that has none of its own in [prayerSounds].
  final AdhanSound sound;

  final Map<String, AdhanSound> prayerSounds;

  AdhanSound soundFor(String prayer) => prayerSounds[prayer] ?? sound;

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
      _copyWith(modes: {...modes, prayer: mode});

  PrayerAlertPreferences withReminderMinutes(int minutes) =>
      _copyWith(reminderMinutes: minutes);

  PrayerAlertPreferences withSound(AdhanSound sound) => _copyWith(sound: sound);

  /// Gives [prayer] its own adhan, or with null the same one as the rest.
  PrayerAlertPreferences withPrayerSound(String prayer, AdhanSound? sound) =>
      _copyWith(
        prayerSounds: {
          for (final MapEntry(:key, :value) in prayerSounds.entries)
            if (key != prayer) key: value,
          if (sound != null) prayer: sound,
        },
      );

  PrayerAlertPreferences _copyWith({
    Map<String, PrayerAlertMode>? modes,
    int? reminderMinutes,
    AdhanSound? sound,
    Map<String, AdhanSound>? prayerSounds,
  }) => PrayerAlertPreferences(
    modes: modes ?? this.modes,
    reminderMinutes: reminderMinutes ?? this.reminderMinutes,
    sound: sound ?? this.sound,
    prayerSounds: prayerSounds ?? this.prayerSounds,
  );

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

  /// Storage form of [prayerSounds], e.g. `Fajr:alafasy:takbeer`.
  String encodePrayerSounds() =>
      prayerSounds.entries.map((e) => '${e.key}:${e.value.encode()}').join(',');

  /// Unknown prayers or sounds are dropped, so they use the general one.
  static Map<String, AdhanSound> decodePrayerSounds(String? stored) {
    final result = <String, AdhanSound>{};
    for (final entry in (stored ?? '').split(',')) {
      final split = entry.indexOf(':');
      if (split < 0) continue;
      final prayer = entry.substring(0, split);
      final sound = AdhanSound.tryDecode(entry.substring(split + 1));
      if (prayerNames.contains(prayer) && sound != null) {
        result[prayer] = sound;
      }
    }
    return result;
  }
}
