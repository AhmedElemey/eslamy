import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/listening_progress.dart';

/// Player settings and state kept across app launches.
class PlayerPreferencesService {
  PlayerPreferencesService._();

  static const _progressKey = 'listening_progress';
  static const _speedKey = 'playback_speed';
  static const _stopAtEndKey = 'stop_at_surah_end';
  static const _favoriteRecitersKey = 'favorite_reciters';

  static Future<ListeningProgress?> loadProgress() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_progressKey);
    if (raw == null) return null;
    try {
      return ListeningProgress.fromJson(
        jsonDecode(raw) as Map<String, dynamic>,
      );
    } catch (_) {
      return null;
    }
  }

  /// Null clears it: everything was heard to the end.
  static Future<void> saveProgress(ListeningProgress? progress) async {
    final prefs = await SharedPreferences.getInstance();
    if (progress == null) {
      await prefs.remove(_progressKey);
    } else {
      await prefs.setString(_progressKey, jsonEncode(progress.toJson()));
    }
  }

  static Future<double> loadSpeed() async =>
      (await SharedPreferences.getInstance()).getDouble(_speedKey) ?? 1;

  static Future<void> saveSpeed(double speed) async {
    await (await SharedPreferences.getInstance()).setDouble(_speedKey, speed);
  }

  static Future<bool> loadStopAtEnd() async =>
      (await SharedPreferences.getInstance()).getBool(_stopAtEndKey) ?? false;

  static Future<void> saveStopAtEnd(bool stop) async {
    await (await SharedPreferences.getInstance()).setBool(_stopAtEndKey, stop);
  }

  static Future<List<String>> loadFavoriteReciters() async =>
      (await SharedPreferences.getInstance()).getStringList(
        _favoriteRecitersKey,
      ) ??
      const [];

  static Future<void> saveFavoriteReciters(List<String> keys) async {
    await (await SharedPreferences.getInstance()).setStringList(
      _favoriteRecitersKey,
      keys,
    );
  }
}
