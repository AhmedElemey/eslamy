import 'package:sqflite/sqflite.dart';
import 'package:flutter/material.dart';
import 'package:path/path.dart';

import '../../../core/notifications/adhan_sound.dart';
import '../../../core/notifications/prayer_alert_preferences.dart';
import '../../../core/widget/widget_content_kind.dart';

class SettingsDatabase {
  static final SettingsDatabase _instance = SettingsDatabase._internal();
  factory SettingsDatabase() => _instance;
  SettingsDatabase._internal();

  Database? _database;

  Future<Database> get database async {
    _database ??= await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final databasesPath = await getDatabasesPath();
    final path = join(databasesPath, 'settings.db');

    return await openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE app_settings (
            key TEXT PRIMARY KEY,
            value TEXT
          )
        ''');
        await db.insert('app_settings', {'key': 'werd_time', 'value': ''});
      },
    );
  }

  Future<void> setValue(String key, String value) async {
    final db = await database;
    await db.insert('app_settings', {
      'key': key,
      'value': value,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<String?> getValue(String key) async {
    final db = await database;
    final res = await db.query(
      'app_settings',
      where: 'key = ?',
      whereArgs: [key],
      limit: 1,
    );
    if (res.isEmpty) return null;
    return res.first['value'] as String?;
  }

  Future<TimeOfDay?> getTimeValue(String key) async {
    final val = await getValue(key);
    if (val == null || val.isEmpty) return null;
    final parts = val.split(':');
    if (parts.length != 2) return null;
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    if (h == null || m == null) return null;
    return TimeOfDay(hour: h, minute: m);
  }

  Future<void> setTimeValue(String key, TimeOfDay time) async {
    final hh = time.hour.toString().padLeft(2, '0');
    final mm = time.minute.toString().padLeft(2, '0');
    await setValue(key, '$hh:$mm');
  }

  Future<TimeOfDay?> getWerdTime() => getTimeValue('werd_time');

  Future<void> setWerdTime(TimeOfDay time) => setTimeValue('werd_time', time);

  Future<bool> getAdhanEnabled() async {
    final val = await getValue('adhan_enabled');
    return val != '0'; // enabled by default until explicitly turned off
  }

  Future<void> setAdhanEnabled(bool enabled) =>
      setValue('adhan_enabled', enabled ? '1' : '0');

  /// Whether the user agreed to download the other callers' adhans.
  Future<bool> getAdhanDownloadsAccepted() async =>
      await getValue('adhan_downloads') == '1';

  Future<void> setAdhanDownloadsAccepted() => setValue('adhan_downloads', '1');

  Future<PrayerAlertPreferences> getPrayerAlertPreferences() async {
    final minutes = int.tryParse(
      await getValue('prayer_reminder_minutes') ?? '',
    );
    return PrayerAlertPreferences(
      modes: PrayerAlertPreferences.decodeModes(
        await getValue('prayer_alert_modes'),
      ),
      reminderMinutes: minutes ?? PrayerAlertPreferences.defaultReminderMinutes,
      sound:
          AdhanSound.tryDecode(await getValue('adhan_sound')) ??
          const AdhanSound(),
      prayerSounds: PrayerAlertPreferences.decodePrayerSounds(
        await getValue('adhan_prayer_sounds'),
      ),
    );
  }

  Future<void> setPrayerAlertPreferences(PrayerAlertPreferences prefs) async {
    await setValue('prayer_alert_modes', prefs.encodeModes());
    await setValue('prayer_reminder_minutes', '${prefs.reminderMinutes}');
    await setValue('adhan_sound', prefs.sound.encode());
    await setValue('adhan_prayer_sounds', prefs.encodePrayerSounds());
  }

  /// Days added to the Umm al-Qura date where the month starts on another day.
  Future<int> getHijriAdjustment() async =>
      int.tryParse(await getValue('hijri_adjustment') ?? '') ?? 0;

  Future<void> setHijriAdjustment(int days) =>
      setValue('hijri_adjustment', '$days');

  /// Minutes before Fajr at which the imsakiya shows imsak.
  Future<int> getImsakMinutes() async =>
      int.tryParse(await getValue('ramadan_imsak_minutes') ?? '') ?? 10;

  Future<void> setImsakMinutes(int minutes) =>
      setValue('ramadan_imsak_minutes', '$minutes');

  /// The content kinds rotating through the home-screen widget, and their
  /// order. Defaults to every kind enabled — matches the widget's behavior
  /// before this preference existed.
  Future<List<WidgetContentKind>> getWidgetEnabledKinds() async {
    final val = await getValue('widget_enabled_kinds');
    if (val == null || val.isEmpty) return WidgetContentKind.values;
    final kinds =
        val
            .split(',')
            .map(WidgetContentKindX.fromStorageKey)
            .whereType<WidgetContentKind>()
            .toList();
    return kinds.isEmpty ? WidgetContentKind.values : kinds;
  }

  Future<void> setWidgetEnabledKinds(List<WidgetContentKind> kinds) => setValue(
    'widget_enabled_kinds',
    kinds.map((k) => k.storageKey).join(','),
  );

  /// Seconds after which the rotating home-screen widget moves on by itself,
  /// 0 for never.
  Future<int> getWidgetTurnSeconds() async =>
      int.tryParse(await getValue('widget_turn_seconds') ?? '') ?? 30;

  Future<void> setWidgetTurnSeconds(int seconds) =>
      setValue('widget_turn_seconds', '$seconds');
}
