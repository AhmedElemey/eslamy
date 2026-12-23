import 'dart:convert';
import 'dart:math';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/ayah_of_the_day.dart';
import '../models/quran_models.dart';

/// Persists the currently-picked "ayah of the day", mirroring
/// translation_preferences_service.dart's SharedPreferences-backed shape.
class AyahOfTheDayService {
  static const _key = 'ayah_of_the_day';

  Future<AyahOfTheDay?> loadCached() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null) return null;
    try {
      return AyahOfTheDay.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  Future<void> save(AyahOfTheDay ayah) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode(ayah.toJson()));
  }
}

/// `yyyy-MM-dd` key for "today", local time.
String todayDateKey() => dateKeyFor(DateTime.now());

String dateKeyFor(DateTime date) {
  final month = date.month.toString().padLeft(2, '0');
  final day = date.day.toString().padLeft(2, '0');
  return '${date.year}-$month-$day';
}

/// The surah and ayah number for the day [dateKey] stands for. Always the same
/// for a given day, so the home-screen widget can know the coming days' ayahs.
(QuranChapter, int) pickAyahForDay(
  List<QuranChapter> chapters,
  String dateKey,
) {
  final random = Random(int.parse(dateKey.replaceAll('-', '')));
  final chapter = chapters[random.nextInt(chapters.length)];
  return (chapter, 1 + random.nextInt(chapter.numberOfAyahs));
}
