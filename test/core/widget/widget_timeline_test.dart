import 'dart:convert';

import 'package:eslamy/core/localization/app_localizations_ar.dart';
import 'package:eslamy/core/localization/app_localizations_en.dart';
import 'package:eslamy/core/widget/widget_content_builder.dart';
import 'package:eslamy/core/widget/widget_timeline.dart';
import 'package:eslamy/features/duas/data/models/azkar_models.dart';
import 'package:eslamy/features/prayer_times/service/calculation_method.dart';
import 'package:eslamy/features/prayer_times/service/prayer_times_service.dart';
import 'package:eslamy/features/quran/models/ayah_of_the_day.dart';
import 'package:eslamy/features/quran/models/quran_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final cairo = PrayerTimesConfig(
    latitude: 30.0444,
    longitude: 31.2357,
    method: calculationMethodById(calculationMethodFor('Africa/Cairo')),
  );
  final ar = AppLocalizationsAr();
  final en = AppLocalizationsEn();
  final now = DateTime(2026, 12, 23, 14);

  Map<String, dynamic> build({AyahOfTheDay? today, bool english = false}) =>
      jsonDecode(
            WidgetTimeline.build(
              config: cairo,
              l10n: english ? en : ar,
              now: now,
              chapters: const [
                QuranChapter(
                  number: 1,
                  name: 'الفاتحة',
                  englishName: 'Al-Faatiha',
                  englishNameTranslation: 'The Opening',
                  revelationType: 'Meccan',
                  numberOfAyahs: 7,
                ),
              ],
              ayahText: (surah, ayah) => 'نص $surah:$ayah',
              duas: const [
                AzkarItem(
                  id: 1,
                  categoryId: 'general',
                  title: 'Title',
                  arabic: 'دعاء',
                  transliteration: '',
                  translation: 'A dua',
                  source: '',
                  repeat: 1,
                ),
              ],
              today: today,
            ),
          )
          as Map<String, dynamic>;

  test('covers yesterday and the coming 30 days, five prayers a day', () {
    final json = build();
    final days = json['days'] as List;
    expect(days, hasLength(31));
    expect(days.first['day'], '2026-12-22');
    expect(days.last['day'], '2027-01-21');
    final times = [for (final d in days) ...(d['times'] as List).cast<int>()];
    expect(times, hasLength(31 * 5));
    expect(times, orderedEquals([...times]..sort()));
    expect(json['names'], hasLength(5));
    expect(json['left'], contains('%s'));
  });

  test('the next prayer after Isha is tomorrow\'s Fajr', () {
    final night = DateTime(2026, 12, 23, 23);
    final (day, prayer) = WidgetContentBuilder.nextPrayer(cairo, night);
    expect(prayer.name, 'Fajr');
    expect(day.date.day, 24);
    final schedule = WidgetContentBuilder.prayerSchedule(cairo, night, ar);
    expect(schedule.map((e) => e.isNext), [true, false, false, false, false]);
  });

  test('sunrise is not shown as the next prayer', () {
    final (_, prayer) = WidgetContentBuilder.nextPrayer(
      cairo,
      DateTime(2026, 12, 23, 6),
    );
    expect(prayer.name, 'Dhuhr');
  });

  test('Arabic dates keep whole names, others are shortened', () {
    expect(WidgetContentBuilder.compactDate(now, ar), 'الأربعاء 23 ديسمبر');
    expect(WidgetContentBuilder.compactDate(now, en), 'Wed 23 Dec');
  });

  test('Arabic content has no English, and today keeps its translation', () {
    final day = (build()['days'] as List)[1];
    expect(day['ayah'][2], contains('الفاتحة'));
    expect(day['dua'], [ar.homeHighlightDuaOfDayTitle, 'دعاء', '']);

    const today = AyahOfTheDay(
      chapterNumber: 1,
      chapterArabicName: 'الفاتحة',
      chapterEnglishName: 'Al-Faatiha',
      verseNumber: 2,
      arabicText: 'نص',
      translationText: 'Praise be to God',
      dateKey: '2026-12-23',
    );
    final days = build(today: today, english: true)['days'] as List;
    expect(days[1]['ayah'][2], 'Praise be to God');
    expect(days[2]['ayah'][2], contains('Al-Faatiha'));
  });

  test('an Arabic tafsir is not shown in another language', () {
    const ayah = AyahOfTheDay(
      chapterNumber: 1,
      chapterArabicName: 'الفاتحة',
      chapterEnglishName: 'Al-Faatiha',
      verseNumber: 2,
      arabicText: 'نص',
      translationText: 'الثناء على الله',
      dateKey: '2026-12-23',
    );
    expect(
      WidgetContentBuilder.ayah(ayah, en).secondary,
      contains('Al-Faatiha'),
    );
  });
}
