import 'dart:convert';

import '../../features/duas/data/azkar_cache_database.dart';
import '../../features/duas/data/azkar_local_datasource.dart';
import '../../features/duas/data/models/azkar_models.dart';
import '../../features/duas/presentation/controllers/azkar_providers.dart';
import '../../features/hijri_calendar/service/hijri_calendar_service.dart';
import '../../features/prayer_times/presentation/widgets/prayer_name_localizer.dart';
import '../../features/prayer_times/service/prayer_times_service.dart';
import '../../features/quran/models/ayah_of_the_day.dart';
import '../../features/quran/models/quran_models.dart';
import '../../features/quran/service/ayah_of_the_day_service.dart';
import '../../features/quran/service/quran_local_source.dart';
import '../localization/app_localizations.dart';
import 'widget_content.dart';
import 'widget_content_builder.dart';

/// Everything the Android home-screen widget shows over the coming days, as
/// one JSON document. EslamyWidgetProvider picks the right day, next prayer
/// and countdown out of it by itself, so the widget stays correct for weeks
/// without the app being opened.
class WidgetTimeline {
  WidgetTimeline._();

  static const int days = 30;

  /// Reads the bundled ayahs and duas and builds the timeline from them.
  /// [today] is the ayah of the day with its translation, if it is known.
  static Future<String> load({
    required PrayerTimesConfig config,
    required AppLocalizations l10n,
    AyahOfTheDay? today,
  }) async {
    final quran = await QuranLocalSource.instance.text();
    return build(
      config: config,
      l10n: l10n,
      now: DateTime.now(),
      chapters: quran.surahs,
      ayahText: (surah, ayah) => quran.ayah(surah, ayah).text,
      duas: await loadDuasOfTheDay(
        AzkarCacheDatabase(),
        AzkarLocalDataSource(),
      ),
      today: today,
    );
  }

  static String build({
    required PrayerTimesConfig config,
    required AppLocalizations l10n,
    required DateTime now,
    required List<QuranChapter> chapters,
    required String Function(int surah, int ayah) ayahText,
    required List<AzkarItem> duas,
    AyahOfTheDay? today,
  }) {
    final hijri = HijriCalendarService(adjustment: config.hijriAdjustment);

    AyahOfTheDay ayahFor(DateTime day) {
      final key = dateKeyFor(day);
      if (today != null && today.dateKey == key) return today;
      final (chapter, verse) = pickAyahForDay(chapters, key);
      return AyahOfTheDay(
        chapterNumber: chapter.number,
        chapterArabicName: chapter.name,
        chapterEnglishName: chapter.englishName,
        verseNumber: verse,
        arabicText: ayahText(chapter.number, verse),
        translationText: '',
        dateKey: key,
      );
    }

    List<String> text(WidgetContent c) => [c.kicker, c.primary, c.secondary];

    return jsonEncode({
      'rtl': l10n.localeName == 'ar',
      'am': l10n.amLabel,
      'pm': l10n.pmLabel,
      'next': l10n.widgetNextPrayerTitle,
      // Chronometer replaces %s with the running countdown.
      'left': l10n.widgetTimeLeft('%s'),
      'names': [
        for (final p in WidgetContentBuilder.dailyPrayers(config.timesFor(now)))
          localizedPrayerName(l10n, p.name),
      ],
      'days': [
        // From yesterday: see WidgetContentBuilder.nextPrayer.
        for (var i = -1; i < days; i++)
          if (DateTime(now.year, now.month, now.day + i) case final day)
            {
              'day': dateKeyFor(day),
              'date': WidgetContentBuilder.compactDate(day, l10n),
              'hijriShort': WidgetContentBuilder.hijriDayMonth(
                hijri,
                day,
                l10n,
              ),
              'times': [
                for (final p in WidgetContentBuilder.dailyPrayers(
                  config.timesFor(day),
                ))
                  p.time.millisecondsSinceEpoch,
              ],
              'ayah': text(WidgetContentBuilder.ayah(ayahFor(day), l10n)),
              if (duas.isNotEmpty)
                'dua': text(
                  WidgetContentBuilder.dua(pickDuaForDay(duas, day), l10n),
                ),
              'hijri': text(WidgetContentBuilder.hijri(hijri, day, l10n)),
            },
      ],
    });
  }
}
