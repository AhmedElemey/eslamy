import 'package:flutter/widgets.dart';

import 'app_localizations.dart';

bool isArabicLocale(BuildContext context) =>
    Localizations.localeOf(context).languageCode == 'ar';

String localizedHijriMonthName(AppLocalizations l10n, int month) {
  return switch (month) {
    1 => l10n.hijriMonthMuharram,
    2 => l10n.hijriMonthSafar,
    3 => l10n.hijriMonthRabiAlAwwal,
    4 => l10n.hijriMonthRabiAlThani,
    5 => l10n.hijriMonthJumadaAlAwwal,
    6 => l10n.hijriMonthJumadaAlThani,
    7 => l10n.hijriMonthRajab,
    8 => l10n.hijriMonthShaban,
    9 => l10n.hijriMonthRamadan,
    10 => l10n.hijriMonthShawwal,
    11 => l10n.hijriMonthDhuAlQidah,
    12 => l10n.hijriMonthDhuAlHijjah,
    _ => '',
  };
}

String localizedHijriDateAh(
  AppLocalizations l10n, {
  required int day,
  required int month,
  required int year,
}) {
  return l10n.hijriDateAh(day, localizedHijriMonthName(l10n, month), year);
}

String localizedChapterName({
  required BuildContext context,
  required String arabicName,
  required String englishName,
}) {
  return isArabicLocale(context) ? arabicName : englishName;
}

String localizedReciterName({
  required BuildContext context,
  required String arabicName,
  required String englishName,
}) {
  return isArabicLocale(context) ? arabicName : englishName;
}

String localizedReciterStyle(AppLocalizations l10n, String style) {
  return switch (style) {
    'Mujawwad (Melodic)' => l10n.reciterStyleMujawwadMelodic,
    'Murattal (Slow)' => l10n.reciterStyleMurattalSlow,
    'Modern' => l10n.reciterStyleModern,
    'Traditional' => l10n.reciterStyleTraditional,
    'Murattal' => l10n.reciterStyleMurattal,
    'Muallim (Teaching)' => l10n.reciterStyleMuallim,
    _ => style,
  };
}

String localizedDhikrName(AppLocalizations l10n, String id, String fallback) {
  return switch (id) {
    'subhanallah' => l10n.dhikrSubhanAllah,
    'alhamdulillah' => l10n.dhikrAlhamdulillah,
    'allahuakbar' => l10n.dhikrAllahuAkbar,
    'lailahaillallah' => l10n.dhikrLaIlahaIllaAllah,
    'astaghfirullah' => l10n.dhikrAstaghfirullah,
    'custom' => l10n.dhikrCustom,
    _ => fallback,
  };
}

String localizedTajweedRuleName(
  AppLocalizations l10n,
  String code,
  String fallback,
) {
  return switch (code) {
    'h' => l10n.tajweedHamzatUlWasl,
    's' => l10n.tajweedSilent,
    'l' => l10n.tajweedLamShamsiyyah,
    'n' => l10n.tajweedMaddaNormal,
    'p' => l10n.tajweedMaddaPermissible,
    'm' => l10n.tajweedMaddaNecessary,
    'q' => l10n.tajweedQalqalah,
    'o' => l10n.tajweedMaddaObligatory,
    'c' => l10n.tajweedIkhfaShafawi,
    'f' => l10n.tajweedIkhfa,
    'w' => l10n.tajweedIdghamShafawi,
    'i' => l10n.tajweedIqlab,
    'a' => l10n.tajweedIdghamGhunnah,
    'u' => l10n.tajweedIdghamNoGhunnah,
    'd' => l10n.tajweedIdghamMutajanisayn,
    'b' => l10n.tajweedIdghamMutaqaribayn,
    'g' => l10n.tajweedGhunnah,
    _ => fallback,
  };
}

String localizedHadithBookName(
  AppLocalizations l10n,
  String slug,
  String fallback,
) {
  return switch (slug) {
    'bukhari' => l10n.hadithBookBukhari,
    'muslim' => l10n.hadithBookMuslim,
    'abudawud' => l10n.hadithBookAbuDawud,
    'tirmidhi' => l10n.hadithBookTirmidhi,
    'nasai' => l10n.hadithBookNasai,
    'ibnmajah' => l10n.hadithBookIbnMajah,
    'malik' => l10n.hadithBookMalik,
    'nawawi' => l10n.hadithBookNawawi,
    'qudsi' => l10n.hadithBookQudsi,
    _ => fallback,
  };
}

String localizedAzkarCategoryName(
  AppLocalizations l10n,
  String id,
  String fallback,
) {
  return switch (id) {
    'morning' => l10n.azkarCategoryMorning,
    'evening' => l10n.azkarCategoryEvening,
    'wudu' => l10n.azkarCategoryWudu,
    'prayer' => l10n.azkarCategoryPrayer,
    'after_prayer' => l10n.azkarCategoryAfterPrayer,
    'sleep' => l10n.azkarCategorySleep,
    'food' => l10n.azkarCategoryFood,
    'travel' => l10n.azkarCategoryTravel,
    'home' => l10n.azkarCategoryHome,
    'masjid' => l10n.azkarCategoryMasjid,
    'distress' => l10n.azkarCategoryDistress,
    'forgiveness' => l10n.azkarCategoryForgiveness,
    'illness' => l10n.azkarCategoryIllness,
    'weather' => l10n.azkarCategoryWeather,
    'knowledge' => l10n.azkarCategoryKnowledge,
    'parents' => l10n.azkarCategoryParents,
    'guidance' => l10n.azkarCategoryGuidance,
    'gratitude' => l10n.azkarCategoryGratitude,
    'protection' => l10n.azkarCategoryProtection,
    'dhikr' => l10n.azkarCategoryDhikr,
    'marriage' => l10n.azkarCategoryMarriage,
    'hajj' => l10n.azkarCategoryHajj,
    'grief' => l10n.azkarCategoryGrief,
    'children' => l10n.azkarCategoryChildren,
    'business' => l10n.azkarCategoryBusiness,
    'night_prayer' => l10n.azkarCategoryNightPrayer,
    'quran_recitation' => l10n.azkarCategoryQuranRecitation,
    _ => fallback,
  };
}

String localizedAzkarCategoryDescription(
  AppLocalizations l10n,
  String id,
  String fallback,
) {
  return switch (id) {
    'morning' => l10n.azkarCategoryMorningDescription,
    'evening' => l10n.azkarCategoryEveningDescription,
    'wudu' => l10n.azkarCategoryWuduDescription,
    'prayer' => l10n.azkarCategoryPrayerDescription,
    'after_prayer' => l10n.azkarCategoryAfterPrayerDescription,
    'sleep' => l10n.azkarCategorySleepDescription,
    'food' => l10n.azkarCategoryFoodDescription,
    'travel' => l10n.azkarCategoryTravelDescription,
    'home' => l10n.azkarCategoryHomeDescription,
    'masjid' => l10n.azkarCategoryMasjidDescription,
    'distress' => l10n.azkarCategoryDistressDescription,
    'forgiveness' => l10n.azkarCategoryForgivenessDescription,
    'illness' => l10n.azkarCategoryIllnessDescription,
    'weather' => l10n.azkarCategoryWeatherDescription,
    'knowledge' => l10n.azkarCategoryKnowledgeDescription,
    'parents' => l10n.azkarCategoryParentsDescription,
    'guidance' => l10n.azkarCategoryGuidanceDescription,
    'gratitude' => l10n.azkarCategoryGratitudeDescription,
    'protection' => l10n.azkarCategoryProtectionDescription,
    'dhikr' => l10n.azkarCategoryDhikrDescription,
    'marriage' => l10n.azkarCategoryMarriageDescription,
    'hajj' => l10n.azkarCategoryHajjDescription,
    'grief' => l10n.azkarCategoryGriefDescription,
    'children' => l10n.azkarCategoryChildrenDescription,
    'business' => l10n.azkarCategoryBusinessDescription,
    'night_prayer' => l10n.azkarCategoryNightPrayerDescription,
    'quran_recitation' => l10n.azkarCategoryQuranRecitationDescription,
    _ => fallback,
  };
}

String localizedWeekdayName(AppLocalizations l10n, DateTime date) =>
    switch (date.weekday) {
      DateTime.monday => l10n.weekdayMonday,
      DateTime.tuesday => l10n.weekdayTuesday,
      DateTime.wednesday => l10n.weekdayWednesday,
      DateTime.thursday => l10n.weekdayThursday,
      DateTime.friday => l10n.weekdayFriday,
      DateTime.saturday => l10n.weekdaySaturday,
      _ => l10n.weekdaySunday,
    };

String localizedMonthName(AppLocalizations l10n, int month) => switch (month) {
  1 => l10n.monthJanuary,
  2 => l10n.monthFebruary,
  3 => l10n.monthMarch,
  4 => l10n.monthApril,
  5 => l10n.monthMay,
  6 => l10n.monthJune,
  7 => l10n.monthJuly,
  8 => l10n.monthAugust,
  9 => l10n.monthSeptember,
  10 => l10n.monthOctober,
  11 => l10n.monthNovember,
  _ => l10n.monthDecember,
};

/// E.g. "Monday 8 February".
String localizedDayAndMonth(AppLocalizations l10n, DateTime date) =>
    '${localizedWeekdayName(l10n, date)} ${date.day} '
    '${localizedMonthName(l10n, date.month)}';

/// 12-hour time, e.g. "5:13 PM", or "5:13" without [period].
String localizedClockTime(
  AppLocalizations l10n,
  DateTime time, {
  bool period = true,
}) {
  final hour = time.hour % 12 == 0 ? 12 : time.hour % 12;
  final clock = '$hour:${time.minute.toString().padLeft(2, '0')}';
  if (!period) return clock;
  return '$clock ${time.hour >= 12 ? l10n.pmLabel : l10n.amLabel}';
}
