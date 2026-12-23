import '../../features/duas/data/models/azkar_models.dart';
import '../../features/hijri_calendar/presentation/controllers/hijri_calendar_providers.dart';
import '../../features/hijri_calendar/service/hijri_calendar_service.dart';
import '../../features/prayer_times/models/prayer_times.dart';
import '../../features/prayer_times/presentation/widgets/prayer_name_localizer.dart';
import '../../features/prayer_times/service/prayer_times_service.dart';
import '../../features/quran/models/ayah_of_the_day.dart';
import '../localization/app_localizations.dart';
import '../localization/display_names.dart';
import 'widget_content.dart';
import 'widget_content_kind.dart';

/// Turns the app's data into the exact text the home/lock screen widgets
/// show. Shared by what is pushed to the native widgets (WidgetTimeline) and
/// the in-app preview (WidgetCustomizationPage).
class WidgetContentBuilder {
  WidgetContentBuilder._();

  static final _arabicLetter = RegExp(r'[\u0600-\u06FF]');

  /// The five daily prayers of [day], without Sunrise.
  static List<PrayerTime> dailyPrayers(DailyPrayerTimes day) =>
      day.prayers.where((p) => p.name != 'Sunrise').toList();

  /// The next prayer after [now] and the day it belongs to: tomorrow's Fajr
  /// once Isha has passed. Starts yesterday, because far north in summer Isha
  /// can fall after midnight.
  static (DailyPrayerTimes, PrayerTime) nextPrayer(
    PrayerTimesConfig config,
    DateTime now,
  ) {
    for (var i = -1; ; i++) {
      final day = config.timesFor(DateTime(now.year, now.month, now.day + i));
      for (final prayer in dailyPrayers(day)) {
        if (prayer.time.isAfter(now)) return (day, prayer);
      }
    }
  }

  /// Primary line is the next prayer (name, time); secondary is the day's full
  /// schedule, for the iOS Lock Screen widget.
  static WidgetContent prayer(
    PrayerTimesConfig config,
    DateTime now,
    AppLocalizations l10n,
  ) {
    final (day, prayer) = nextPrayer(config, now);
    return WidgetContent(
      kind: WidgetContentKind.prayer,
      kicker: l10n.widgetNextPrayerTitle,
      primary:
          '${localizedPrayerName(l10n, prayer.name)} · ${_formatTime(prayer.time, l10n)}',
      secondary: day.prayers
          .map(
            (p) =>
                '${localizedPrayerName(l10n, p.name)} ${_formatTime(p.time, l10n)}',
          )
          .join(' · '),
    );
  }

  /// The five prayers of the next prayer's day, with that one marked.
  static List<PrayerScheduleEntry> prayerSchedule(
    PrayerTimesConfig config,
    DateTime now,
    AppLocalizations l10n,
  ) {
    final (day, next) = nextPrayer(config, now);
    return [
      for (final p in dailyPrayers(day))
        PrayerScheduleEntry(
          name: localizedPrayerName(l10n, p.name),
          // No AM/PM suffix here (unlike _formatTime): 5 equal-width
          // columns don't have room for it, and the next-prayer line
          // right above already gives the day-half context.
          time: _formatTimeCompact(p.time),
          isNext: p.name == next.name,
        ),
    ];
  }

  /// [date] for the header row, e.g. "Sat 22 Aug". Arabic names are written in
  /// full: cut to three letters, most weekdays would all read "الأ" or "الث".
  static String compactDate(DateTime date, AppLocalizations l10n) {
    final weekdays = [
      l10n.weekdayMonday,
      l10n.weekdayTuesday,
      l10n.weekdayWednesday,
      l10n.weekdayThursday,
      l10n.weekdayFriday,
      l10n.weekdaySaturday,
      l10n.weekdaySunday,
    ];
    final months = [
      l10n.monthJanuary,
      l10n.monthFebruary,
      l10n.monthMarch,
      l10n.monthApril,
      l10n.monthMay,
      l10n.monthJune,
      l10n.monthJuly,
      l10n.monthAugust,
      l10n.monthSeptember,
      l10n.monthOctober,
      l10n.monthNovember,
      l10n.monthDecember,
    ];
    String short(String s) =>
        l10n.localeName == 'ar' || s.length <= 3 ? s : s.substring(0, 3);
    return '${short(weekdays[date.weekday - 1])} ${date.day} ${short(months[date.month - 1])}';
  }

  /// Under the ayah: where it is from in Arabic, otherwise its translation
  /// when there is one. The chosen translation can be an Arabic tafsir, which
  /// would be out of place in another language.
  static WidgetContent ayah(AyahOfTheDay ayah, AppLocalizations l10n) {
    final arabic = l10n.localeName == 'ar';
    return WidgetContent(
      kind: WidgetContentKind.ayah,
      kicker: l10n.homeHighlightAyahOfDayTitle,
      primary: ayah.arabicText,
      secondary:
          arabic ||
                  ayah.translationText.isEmpty ||
                  _arabicLetter.hasMatch(ayah.translationText)
              ? l10n.homeHighlightSurahAyahLabel(
                arabic ? ayah.chapterArabicName : ayah.chapterEnglishName,
                ayah.verseNumber,
              )
              : ayah.translationText,
    );
  }

  static WidgetContent dua(AzkarItem dua, AppLocalizations l10n) =>
      WidgetContent(
        kind: WidgetContentKind.dua,
        kicker: l10n.homeHighlightDuaOfDayTitle,
        primary: dua.arabic,
        // The translations are English.
        secondary: l10n.localeName == 'ar' ? '' : dua.translation,
      );

  static WidgetContent hijri(
    HijriCalendarService service,
    DateTime day,
    AppLocalizations l10n,
  ) {
    final hijri = service.hijriFor(day);
    // The nearest upcoming occasion, rather than repeating the Gregorian date
    // that is already on screen.
    final next = upcomingHolidays(service, day).first;
    return WidgetContent(
      kind: WidgetContentKind.hijri,
      kicker: l10n.widgetHijriDateTitle,
      primary: localizedHijriDateAh(
        l10n,
        day: hijri.day,
        month: hijri.month,
        year: hijri.year,
      ),
      secondary:
          '${next.holiday.localizedName(l10n)} · ${_holidayCountdown(next.daysRemaining, l10n)}',
    );
  }

  /// "14 Rajab", for next to the Gregorian date.
  static String hijriDayMonth(
    HijriCalendarService service,
    DateTime day,
    AppLocalizations l10n,
  ) {
    final hijri = service.hijriFor(day);
    return '${hijri.day} ${localizedHijriMonthName(l10n, hijri.month)}';
  }

  static String _holidayCountdown(int days, AppLocalizations l10n) {
    if (days == 0) return l10n.todayCountdown;
    if (days == 1) return l10n.tomorrowCountdown;
    return l10n.inDaysCountdown(days);
  }

  static String _formatTime(DateTime t, AppLocalizations l10n) =>
      '${_formatTimeCompact(t)} ${t.hour >= 12 ? l10n.pmLabel : l10n.amLabel}';

  static String _formatTimeCompact(DateTime t) {
    final hour = t.hour % 12 == 0 ? 12 : t.hour % 12;
    return '$hour:${t.minute.toString().padLeft(2, '0')}';
  }
}
