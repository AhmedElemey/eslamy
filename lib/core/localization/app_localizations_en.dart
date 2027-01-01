// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Eslamy';

  @override
  String get retry => 'Retry';

  @override
  String get cancel => 'Cancel';

  @override
  String get ok => 'OK';

  @override
  String get errorPageTitle => 'Error';

  @override
  String get errorOccurredTitle => 'An error occurred';

  @override
  String get somethingWentWrongGeneric => 'Something went wrong';

  @override
  String get goBack => 'Go Back';

  @override
  String get goHome => 'Go Home';

  @override
  String get noNetworkTitle => 'No Internet Connection';

  @override
  String get noNetworkMessage =>
      'Please connect to the internet and try again.';

  @override
  String get noNetworkContinueOffline => 'Continue offline';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get sectionAppearance => 'Appearance';

  @override
  String get themeSystem => 'System';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get sectionLanguage => 'Language';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageArabic => 'Arabic';

  @override
  String get languageItalian => 'Italian';

  @override
  String get sectionTextSize => 'Text size';

  @override
  String get textSizeDescription =>
      'Adjust the text size across the app. 0 is default.';

  @override
  String get sectionDailyWerdTime => 'Daily Wird time';

  @override
  String get pickTime => 'Pick time';

  @override
  String get scheduleButton => 'Schedule';

  @override
  String get werdTimeSavedAndScheduled => 'Wird time saved and scheduled';

  @override
  String get reminderScheduled => 'Reminder scheduled';

  @override
  String get notificationsDisabledMessage =>
      'Notifications are disabled. Enable them in system settings.';

  @override
  String get testNowButton => 'Test now';

  @override
  String get testNotificationTitle => 'Test Notification';

  @override
  String get testNotificationBody => 'If you see this, notifications work';

  @override
  String get homeGreetingAssalamuAlaikum => 'ASSALAMU ALAIKUM';

  @override
  String get homeWelcomeBack => 'Welcome back';

  @override
  String get tabSurah => 'Surah';

  @override
  String get tabPara => 'Juz';

  @override
  String get tabPage => 'Page';

  @override
  String get tabHizb => 'Hizb';

  @override
  String get quranOriginMeccan => 'MECCAN';

  @override
  String get quranOriginMedinian => 'MEDINIAN';

  @override
  String versesCountCaps(int count) {
    return '$count VERSES';
  }

  @override
  String get streakStatLabel => 'streak';

  @override
  String get streakDetailTitle => 'Reading Streak';

  @override
  String get streakExplanationBody =>
      'Your streak counts consecutive days you\'ve opened Eslamy. Come back daily to keep it going.';

  @override
  String get memorizedStatLabel => 'memorized';

  @override
  String streakDaysShort(num count) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.compact(
      locale: localeName,
    );
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString days',
      one: '1 day',
    );
    return '$_temp0';
  }

  @override
  String memorizedOutOfTotal(int count, int total) {
    return '$count / $total';
  }

  @override
  String get qiblaDirectionTooltip => 'Qibla direction';

  @override
  String get homeHighlightAyahOfDayTitle => 'AYAH OF THE DAY';

  @override
  String get homeHighlightAyahOfDayError => 'Couldn\'t load today\'s ayah';

  @override
  String homeHighlightSurahAyahLabel(String surah, int ayah) {
    return '$surah · Ayah $ayah';
  }

  @override
  String get homeHighlightContinueReadingTitle => 'CONTINUE READING';

  @override
  String get homeHighlightContinueReadingEmpty =>
      'You haven\'t started reading yet';

  @override
  String get homeHighlightContinueReadingCta => 'Continue';

  @override
  String homeHighlightAyahPageLabel(int ayah, int page) {
    return 'Ayah $ayah · Page $page';
  }

  @override
  String get homeHighlightDuaOfDayTitle => 'DUA OF THE DAY';

  @override
  String get homeHighlightDuaOfDayError => 'Couldn\'t load today\'s dua';

  @override
  String get widgetNextPrayerTitle => 'NEXT PRAYER';

  @override
  String widgetTimeLeft(String time) {
    return '$time left';
  }

  @override
  String get widgetAddToHomeScreen => 'Add to home screen';

  @override
  String get widgetAddPrayerTimes => 'Prayer times';

  @override
  String get widgetAddRotating => 'Rotating';

  @override
  String get widgetAddNote =>
      'Tap the arrows on either widget to go through what you turn on below. “Prayer times” always starts with the prayers, and “Rotating” also moves by itself as often as you choose below.';

  @override
  String get widgetTurnTitle => 'Move by itself';

  @override
  String get widgetTurnDescription =>
      'How long each item stays on the “Rotating” widget before the next one.';

  @override
  String widgetTurnSeconds(int count) {
    return '$count sec';
  }

  @override
  String get widgetTurnMinute => '1 min';

  @override
  String get widgetTurnOff => 'Off';

  @override
  String get widgetHijriDateTitle => 'TODAY\'S HIJRI DATE';

  @override
  String get sectionHomeWidget => 'Home Widget';

  @override
  String get homeWidgetDescription =>
      'Choose what shows on your home screen widget';

  @override
  String get widgetCustomizationIntro =>
      'Turn items on or off to control what rotates through your home screen widget. Each preview below matches what you\'ll see there.';

  @override
  String get widgetCustomizationMinimumOneRequired =>
      'Keep at least one item on.';

  @override
  String get widgetCustomizationLockScreenNote =>
      'Lock Screen widgets you add yourself always show a single topic and aren\'t affected by this.';

  @override
  String get favoritesTitle => 'Favorites';

  @override
  String get bookmarkedHadiths => 'Bookmarked Hadiths';

  @override
  String hadithsSavedCount(num count) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.compact(
      locale: localeName,
    );
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString hadiths saved',
      one: '1 hadith saved',
    );
    return '$_temp0';
  }

  @override
  String get bookmarkedQuran => 'Bookmarked Quran';

  @override
  String surahsSavedCount(num count) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.compact(
      locale: localeName,
    );
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString surahs saved',
      one: '1 surah saved',
    );
    return '$_temp0';
  }

  @override
  String get noQuranFavoritesYetBody =>
      'Tap the heart while listening to a surah\nand it\'ll appear here';

  @override
  String get failedToLoadFavorites => 'Failed to load your favorites';

  @override
  String get noFavoritesYetTitle => 'No favorites yet';

  @override
  String get noFavoritesYetBody =>
      'Start bookmarking hadiths you love\nand they\'ll appear here';

  @override
  String get removedFromFavorites => 'Removed from favorites';

  @override
  String get addedToFavorites => 'Added to favorites';

  @override
  String get clearAllFavoritesTitle => 'Clear All Favorites';

  @override
  String get clearAllFavoritesBody =>
      'Are you sure you want to remove all your favorite hadiths? This action cannot be undone.';

  @override
  String get clearAllButton => 'Clear All';

  @override
  String get allFavoritesCleared => 'All favorites cleared';

  @override
  String get justNow => 'Just now';

  @override
  String daysAgo(num count) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.compact(
      locale: localeName,
    );
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString days ago',
      one: '1 day ago',
    );
    return '$_temp0';
  }

  @override
  String hoursAgo(num count) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.compact(
      locale: localeName,
    );
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString hours ago',
      one: '1 hour ago',
    );
    return '$_temp0';
  }

  @override
  String get hadithCollectionTitle => 'Hadith Collection';

  @override
  String searchBookHint(String bookName) {
    return 'Search $bookName…';
  }

  @override
  String downloadingBookForOffline(String bookName) {
    return 'Downloading $bookName for offline use…';
  }

  @override
  String failedToDownloadWithError(String error) {
    return 'Failed to download\n$error';
  }

  @override
  String get noHadithsMatchSearch => 'No hadiths match your search';

  @override
  String narratedBy(String narrator) {
    return 'Narrated $narrator';
  }

  @override
  String get sharedFromEslamy => 'Shared from Eslamy';

  @override
  String get preparingShare => 'Preparing…';

  @override
  String get shareAsImage => 'Share as image';

  @override
  String get hifzTrackerTitle => 'Hifz Tracker';

  @override
  String get setReviewReminderTooltip => 'Set review reminder';

  @override
  String failedToLoadSurahsWithError(String error) {
    return 'Failed to load surahs\n$error';
  }

  @override
  String noSurahsMatchQuery(String query) {
    return 'No surahs match \"$query\"';
  }

  @override
  String noItemsMatchQuery(String label, String query) {
    return 'No $label matches \"$query\"';
  }

  @override
  String juzNumberLabel(int number) {
    return 'Juz $number';
  }

  @override
  String startsAtSurahAyah(String surahName, int surah, int ayah) {
    return 'Starts at $surahName $surah:$ayah';
  }

  @override
  String get loadingEllipsis => 'Loading…';

  @override
  String versesCount(num count) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.compact(
      locale: localeName,
    );
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString verses',
      one: '1 verse',
    );
    return '$_temp0';
  }

  @override
  String get hifzReviewNotificationTitle => 'Hifz Review';

  @override
  String get hifzReviewNotificationBody =>
      'Time to review what you\'ve memorized';

  @override
  String get dailyReviewReminderScheduled => 'Daily review reminder scheduled';

  @override
  String get prayerTimesTitle => 'Prayer Times';

  @override
  String get prayerFajr => 'Fajr';

  @override
  String get prayerSunrise => 'Sunrise';

  @override
  String get prayerDhuhr => 'Dhuhr';

  @override
  String get prayerAsr => 'Asr';

  @override
  String get prayerMaghrib => 'Maghrib';

  @override
  String get prayerIsha => 'Isha';

  @override
  String get amLabel => 'AM';

  @override
  String get pmLabel => 'PM';

  @override
  String failedToLoadPrayerTimesWithError(String error) {
    return 'Failed to load prayer times\n$error';
  }

  @override
  String get showingCairoFallback =>
      'Showing times for Cairo (default). Enable location for accurate times.';

  @override
  String get enableButton => 'Enable';

  @override
  String get prayerTimesLocationUnavailable =>
      'Couldn\'t get your location. Turn on Location, then try again.';

  @override
  String get findQiblaDirection => 'Find Qibla direction';

  @override
  String get qiblaDirectionTitle => 'Qibla Direction';

  @override
  String qiblaUnavailableWithError(String error) {
    return 'Qibla direction unavailable\n$error';
  }

  @override
  String get waitingForCompassSensor =>
      'Waiting for compass sensor…\n(not available on all simulators)';

  @override
  String get noCompassSensor => 'This device has no compass sensor.';

  @override
  String get facingQibla => 'Facing Qibla ✓';

  @override
  String get rotateToAlign => 'Rotate to align';

  @override
  String qiblaBearingHeading(String bearing, String heading) {
    return 'Qibla bearing: $bearing°  ·  Heading: $heading°';
  }

  @override
  String get allPrayersDoneLabel => 'ALL PRAYERS DONE';

  @override
  String get nextPrayerLabel => 'NEXT PRAYER';

  @override
  String get fajrResumesAfterMidnight => 'Fajr resumes after midnight';

  @override
  String get couldntLoadPrayerTimes => 'Couldn\'t load prayer times';

  @override
  String get countdownNow => 'now';

  @override
  String countdownHoursMinutes(int h, int m) {
    return 'in ${h}h ${m}m';
  }

  @override
  String countdownMinutes(int m) {
    return 'in ${m}m';
  }

  @override
  String get quranChaptersTitle => 'Quran Chapters';

  @override
  String get pauseAudioTooltip => 'Pause Audio';

  @override
  String get stopAudioTooltip => 'Stop Audio';

  @override
  String get loadingAudio => 'Loading audio...';

  @override
  String playingChapterWithReciter(String name) {
    return 'Playing chapter with reciter: $name';
  }

  @override
  String realAudioNotAvailableReciter(String name) {
    return 'Real audio not available, playing test audio. Reciter: $name';
  }

  @override
  String audioPlaybackErrorWithError(String error) {
    return 'Audio playback error: $error';
  }

  @override
  String playingChapterNumberAudio(int number) {
    return 'Playing Chapter $number audio';
  }

  @override
  String get failedToPlayAudioRetry =>
      'Failed to play audio. Please try again.';

  @override
  String get retryAction => 'Retry';

  @override
  String autoAdvancingToChapter(int number, String name) {
    return 'Auto-advancing to Chapter $number: $name';
  }

  @override
  String get allChaptersCompleted => 'All chapters completed!';

  @override
  String chapterNumberAudioLabel(int number) {
    return 'Chapter $number Audio';
  }

  @override
  String get audioPlayerLabel => 'Audio Player';

  @override
  String get failedToLoadChapters => 'Failed to load chapters';

  @override
  String versesCountRevelationType(int count, String type) {
    return '$count verses • $type';
  }

  @override
  String get playAudioTooltip => 'Play Audio';

  @override
  String chapterWithNameTitle(int number, String name) {
    return 'Chapter $number: $name';
  }

  @override
  String get pauseChapterAudioTooltip => 'Pause Chapter Audio';

  @override
  String get playChapterAudioTooltip => 'Play Chapter Audio';

  @override
  String get loadingChapterAudio => 'Loading chapter audio...';

  @override
  String get chapterAudioStartedPlaying => 'Chapter audio started playing';

  @override
  String get failedToPlayChapterAudioRetry =>
      'Failed to play chapter audio. Please try again.';

  @override
  String get chapterAudioLabel => 'Chapter Audio';

  @override
  String get failedToLoadChapter => 'Failed to load chapter';

  @override
  String get playAudioLabel => 'Play Audio';

  @override
  String get tafseerLabel => 'Tafseer';

  @override
  String chapterVerseTitle(int chapter, int verse) {
    return 'Chapter $chapter, Verse $verse';
  }

  @override
  String playingWithReciter(String name) {
    return 'Playing with reciter: $name';
  }

  @override
  String get audioStartedPlaying => 'Audio started playing';

  @override
  String get audioRecitationLabel => 'Audio Recitation';

  @override
  String get tapPlayToLoadAudio => 'Tap play to load audio';

  @override
  String get toggleTajweedColoringTooltip => 'Toggle Tajweed coloring';

  @override
  String get tajweedLegendTitle => 'Tajweed Legend';

  @override
  String get tajweedLegendSubtitle =>
      'Tap any colored letter in the text to see its rule. Colors match this key.';

  @override
  String get repeatPracticeLabel => 'Repeat for practice';

  @override
  String get tafseerInterpretationLabel => 'Tafseer (Interpretation)';

  @override
  String get noTafseerAvailable => 'No tafseer available for this verse.';

  @override
  String get tafseerMuyassarLabel => 'Tafseer (Muyassar)';

  @override
  String get failedToLoadTafseer => 'Failed to load tafseer';

  @override
  String get quranReciterLabel => 'Quran Reciter';

  @override
  String get selectReciterPlaceholder => 'Select Reciter';

  @override
  String get activeForAudioLabel => 'Active for Audio';

  @override
  String get chooseReciterTitle => 'Choose Reciter';

  @override
  String get searchReciterHint => 'Search reciter by name';

  @override
  String get noRecitersFound => 'No reciters found';

  @override
  String get openAyahRangePlayerTooltip => 'Play surah or ayah range';

  @override
  String get playFullSurahLabel => 'Complete Surah';

  @override
  String get playAyahRangeLabel => 'Ayah Range';

  @override
  String ayahRangeSummary(int from, int to, int count) {
    return 'Ayah $from–$to • $count verses';
  }

  @override
  String fromAyahLabel(int ayah) {
    return 'From $ayah';
  }

  @override
  String toAyahLabel(int ayah) {
    return 'To $ayah';
  }

  @override
  String get reciterRangeFallbackNotice =>
      'This reciter has no separate ayah recordings, so the full surah audio plays instead for this range.';

  @override
  String get reciterRangeUnavailableNotice =>
      'This reciter doesn\'t have separate recordings for each ayah, so an ayah range can\'t be selected. Please choose a different reciter.';

  @override
  String nowPlayingRangeSubtitle(int ayah, int from, int to) {
    return 'Ayah $ayah • range $from–$to';
  }

  @override
  String get nowPlayingPreviousAyahTooltip => 'Previous Ayah';

  @override
  String get nowPlayingNextAyahTooltip => 'Next Ayah';

  @override
  String mushafPageLabel(int page) {
    return 'Page $page';
  }

  @override
  String mushafJuzLabel(int juz) {
    return 'Juz $juz';
  }

  @override
  String get mushafPreviousPageTooltip => 'Previous Page';

  @override
  String get mushafNextPageTooltip => 'Next Page';

  @override
  String get jumpToPageTitle => 'Go to Page';

  @override
  String get fromAyahFieldLabel => 'From';

  @override
  String get toAyahFieldLabel => 'To';

  @override
  String get pageNumberHint => 'Page number';

  @override
  String get pageNotInThisSurah => 'This page isn\'t part of this surah';

  @override
  String get splashTagline =>
      'Your companion for Quran, prayer\n& daily worship';

  @override
  String get dayStreakSingle => 'Day 1 streak';

  @override
  String dayStreakCount(int count) {
    return '$count day streak';
  }

  @override
  String genericErrorWithMessage(String message) {
    return 'Error: $message';
  }

  @override
  String get adhanAlertsTitle => 'Adhan Alerts';

  @override
  String get adhanAlertsDescription =>
      'Get notified at each of the 5 daily prayer times.';

  @override
  String get enabledLabel => 'Enabled';

  @override
  String get stopTooltip => 'Stop';

  @override
  String get previewTooltip => 'Preview';

  @override
  String get tasbihCounterTitle => 'Tasbih Counter';

  @override
  String get resetTooltip => 'Reset';

  @override
  String get targetReached => 'Target reached ✓';

  @override
  String targetLabel(int target) {
    return 'Target: $target';
  }

  @override
  String get tapCircleHint =>
      'Tap the circle to count. Your progress is saved automatically.';

  @override
  String get addCustomDhikrTitle => 'Add Custom Dhikr';

  @override
  String get customDhikrTextLabel => 'Dhikr or dua';

  @override
  String get customDhikrTargetLabel => 'Target count';

  @override
  String get customDhikrTextRequired => 'Enter a dhikr or dua';

  @override
  String get customDhikrTargetInvalid => 'Enter a target greater than 0';

  @override
  String get addButton => 'Add';

  @override
  String get duasAzkarTitle => 'Duas & Azkar';

  @override
  String couldNotLoadAzkarWithError(String error) {
    return 'Could not load Azkar\n$error';
  }

  @override
  String couldNotLoadSectionWithError(String error) {
    return 'Could not load this section\n$error';
  }

  @override
  String get hijriCalendarTitle => 'Hijri Calendar';

  @override
  String get todayLabelCaps => 'TODAY';

  @override
  String hijriDateAh(int day, String month, int year) {
    return '$day $month $year AH';
  }

  @override
  String get hijriMonthMuharram => 'Muharram';

  @override
  String get hijriMonthSafar => 'Safar';

  @override
  String get hijriMonthRabiAlAwwal => 'Rabi\' al-Awwal';

  @override
  String get hijriMonthRabiAlThani => 'Rabi\' al-Thani';

  @override
  String get hijriMonthJumadaAlAwwal => 'Jumada al-Awwal';

  @override
  String get hijriMonthJumadaAlThani => 'Jumada al-Thani';

  @override
  String get hijriMonthRajab => 'Rajab';

  @override
  String get hijriMonthShaban => 'Sha\'ban';

  @override
  String get hijriMonthRamadan => 'Ramadan';

  @override
  String get hijriMonthShawwal => 'Shawwal';

  @override
  String get hijriMonthDhuAlQidah => 'Dhu al-Qi\'dah';

  @override
  String get hijriMonthDhuAlHijjah => 'Dhu al-Hijjah';

  @override
  String get upcomingLabel => 'Upcoming';

  @override
  String get loadingUpcomingOccasions => 'Loading upcoming occasions…';

  @override
  String get noUpcomingOccasions => 'No upcoming occasions found.';

  @override
  String get todayCountdown => 'Today';

  @override
  String get tomorrowCountdown => 'Tomorrow';

  @override
  String inDaysCountdown(int days) {
    return 'in $days days';
  }

  @override
  String get monthJanuary => 'January';

  @override
  String get monthFebruary => 'February';

  @override
  String get monthMarch => 'March';

  @override
  String get monthApril => 'April';

  @override
  String get monthMay => 'May';

  @override
  String get monthJune => 'June';

  @override
  String get monthJuly => 'July';

  @override
  String get monthAugust => 'August';

  @override
  String get monthSeptember => 'September';

  @override
  String get monthOctober => 'October';

  @override
  String get monthNovember => 'November';

  @override
  String get monthDecember => 'December';

  @override
  String get weekdaySun => 'S';

  @override
  String get weekdayMon => 'M';

  @override
  String get weekdayTue => 'T';

  @override
  String get weekdayWed => 'W';

  @override
  String get weekdayThu => 'T';

  @override
  String get weekdayFri => 'F';

  @override
  String get weekdaySat => 'S';

  @override
  String get chooseTranslationTitle => 'Choose Translation';

  @override
  String get searchLanguageHint => 'Search language…';

  @override
  String couldNotLoadLanguagesWithError(String error) {
    return 'Could not load languages\n$error';
  }

  @override
  String get drawerSectionWorship => 'Worship';

  @override
  String get drawerSectionQuranStudy => 'Quran & Study';

  @override
  String get digitalMushaf => 'Digital Mushaf';

  @override
  String get quranTafseerTitle => 'Quran Tafseer';

  @override
  String get ayahSearchTitle => 'Search the ayahs';

  @override
  String get ayahSearchHint => 'Words from an ayah, or 2:255';

  @override
  String get ayahSearchIntro =>
      'Type a few words in Arabic, with or without diacritics.';

  @override
  String ayahSearchFor(String query) {
    return 'Search for \"$query\" in the ayahs';
  }

  @override
  String ayahSearchResults(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ayahs',
      one: '1 ayah',
    );
    return '$_temp0';
  }

  @override
  String ayahSearchNoResults(String query) {
    return 'No ayah matches \"$query\"';
  }

  @override
  String ayahReference(String surah, int ayah) {
    return '$surah, ayah $ayah';
  }

  @override
  String get ayahBookmarksTitle => 'Saved ayahs';

  @override
  String get ayahBookmarksEmpty =>
      'Open an ayah and tap the bookmark to save it here.';

  @override
  String get addAyahBookmarkTooltip => 'Save this ayah';

  @override
  String get removeAyahBookmarkTooltip => 'Remove the bookmark';

  @override
  String get ayahBookmarkAdded => 'Ayah saved';

  @override
  String get ayahBookmarkRemoved => 'Bookmark removed';

  @override
  String get khatmaTitle => 'Khatma';

  @override
  String get khatmaIntro =>
      'Read the whole Quran in the time you choose. Each day you get your share, and if you miss a day the rest is spread again.';

  @override
  String get khatmaDurationLabel => 'Finish in';

  @override
  String khatmaDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days',
      one: '1 day',
    );
    return '$_temp0';
  }

  @override
  String khatmaPages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pages',
      one: '1 page',
    );
    return '$_temp0';
  }

  @override
  String khatmaPagesPerDay(String pages) {
    return 'About $pages a day';
  }

  @override
  String get khatmaCustomDays => 'Other';

  @override
  String get khatmaCustomDaysTitle => 'Number of days';

  @override
  String get khatmaStart => 'Start the khatma';

  @override
  String get khatmaTodayTitle => 'Today\'s reading';

  @override
  String khatmaPageRange(int from, int to) {
    return 'Pages $from to $to';
  }

  @override
  String get khatmaRead => 'Read today\'s part';

  @override
  String get khatmaContinue => 'Continue reading';

  @override
  String get khatmaReadMore => 'Read ahead';

  @override
  String get khatmaTodayDone => 'You finished today\'s reading';

  @override
  String khatmaProgress(int done, int total) {
    return '$done of $total pages';
  }

  @override
  String khatmaDaysLeft(int count) {
    return 'Days left: $count';
  }

  @override
  String get khatmaOverdue =>
      'The time you chose has passed. Carry on at the same pace.';

  @override
  String get khatmaSetPage => 'I reached another page';

  @override
  String get khatmaSetPageTitle => 'Last page you finished';

  @override
  String get khatmaReminder => 'Daily reminder';

  @override
  String get khatmaReminderOff => 'Not set';

  @override
  String get khatmaCancel => 'End this khatma';

  @override
  String get khatmaCancelConfirm =>
      'Your progress in this khatma will be deleted.';

  @override
  String get khatmaFinishPart => 'Done';

  @override
  String get khatmaFinished => 'You completed the Quran. May Allah accept it.';

  @override
  String khatmaCompletedCount(int count) {
    return 'Completed khatmas: $count';
  }

  @override
  String get khatmaHomeEmpty => 'Set a daily reading and complete the Quran';

  @override
  String hifzAyahsProgress(int done, int total) {
    return '$done of $total ayahs memorized';
  }

  @override
  String hifzSurahAyahs(int done, int total) {
    return '$done of $total ayahs';
  }

  @override
  String get hifzSelectRange => 'Mark a range as memorized';

  @override
  String get hifzRemoveSurahTitle => 'Remove this surah?';

  @override
  String get hifzRemoveSurahBody =>
      'Its memorized ayahs and review dates will be deleted.';

  @override
  String get hifzRemoveAction => 'Remove';

  @override
  String get hifzReviewTitle => 'Today\'s review';

  @override
  String hifzReviewDue(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count parts to review',
      one: '1 part to review',
    );
    return '$_temp0';
  }

  @override
  String get hifzReviewNone => 'Nothing to review today';

  @override
  String hifzReviewNext(String date) {
    return 'Next review: $date';
  }

  @override
  String get hifzReviewHelp =>
      'Recite from memory, then show the text to check yourself.';

  @override
  String hifzReviewAyahs(String ranges, int page) {
    return 'Ayahs $ranges • page $page';
  }

  @override
  String get hifzShowText => 'Show the text';

  @override
  String get hifzHideText => 'Hide the text';

  @override
  String get hifzRemembered => 'I know it well';

  @override
  String get hifzForgot => 'Needs work';

  @override
  String get quranTextCredit => 'Quran text: Tanzil Project (tanzil.net)';

  @override
  String get hifzProgress => 'Hifz Progress';

  @override
  String get hadithLabel => 'Hadith';

  @override
  String get quickAccessTasbih => 'Tasbih';

  @override
  String get weekdayMonday => 'Monday';

  @override
  String get weekdayTuesday => 'Tuesday';

  @override
  String get weekdayWednesday => 'Wednesday';

  @override
  String get weekdayThursday => 'Thursday';

  @override
  String get weekdayFriday => 'Friday';

  @override
  String get weekdaySaturday => 'Saturday';

  @override
  String get weekdaySunday => 'Sunday';

  @override
  String get holidayIslamicNewYear => 'Islamic New Year';

  @override
  String get holidayDayOfAshura => 'Day of Ashura';

  @override
  String get holidayMawlidAlNabi => 'Mawlid al-Nabi (Prophet\'s Birthday)';

  @override
  String get holidayStartOfRamadan => 'Start of Ramadan';

  @override
  String get holidayLaylatAlQadr => 'Laylat al-Qadr (est.)';

  @override
  String get holidayEidAlFitr => 'Eid al-Fitr';

  @override
  String get holidayDayOfArafah => 'Day of Arafah';

  @override
  String get holidayEidAlAdha => 'Eid al-Adha';

  @override
  String get navHomeLabel => 'Home';

  @override
  String get navQuranLabel => 'Quran';

  @override
  String get navQiblaLabel => 'Qibla';

  @override
  String get navPrayerLabel => 'Prayer';

  @override
  String get navMoreLabel => 'More';

  @override
  String get searchSurahHint => 'Search by name or number…';

  @override
  String get searchJuzHint => 'Search by number or starting surah…';

  @override
  String get searchPageHint => 'Jump to page number…';

  @override
  String get searchHizbHint => 'Jump to Hizb number…';

  @override
  String get hajjUmrahGuideTitle => 'Hajj & Umrah Guide';

  @override
  String get hajjUmrahDisclaimer =>
      'Ritual steps and dua text are community-sourced (MIT-licensed), not official Ministry of Hajj guidance. Verify with your group\'s scholar before relying on this for your pilgrimage.';

  @override
  String get umrahTrackLabel => 'Umrah';

  @override
  String get hajjTrackLabel => 'Hajj';

  @override
  String get ritualStepsHeading => 'Steps';

  @override
  String get relevantDuasHeading => 'Duas for this step';

  @override
  String get edgeCasesHeading => 'Exceptions & edge cases';

  @override
  String stepsCompletedLabel(int done, int total) {
    return '$done / $total steps';
  }

  @override
  String get tawafSaiCounterTitle => 'Tawaf & Sa\'i Counter';

  @override
  String get tawafModeLabel => 'Tawaf';

  @override
  String get saiModeLabel => 'Sa\'i';

  @override
  String circuitCountLabel(int count, int target) {
    return '$count / $target';
  }

  @override
  String get tawafCompleteMessage =>
      'Tawaf complete — pray 2 rakaat behind Maqam Ibrahim';

  @override
  String get saiCompleteMessage => 'Sa\'i complete';

  @override
  String get pilgrimModeTooltip =>
      'Pilgrim Mode — alerts when near a holy site';

  @override
  String get pilgrimModeLocationDenied =>
      'Location permission is needed for Pilgrim Mode alerts';

  @override
  String pilgrimModeNear(String siteName) {
    return 'You\'re near $siteName';
  }

  @override
  String get nowPlayingTitle => 'Now Playing';

  @override
  String get nowPlayingNextSurahTooltip => 'Next Surah';

  @override
  String get nowPlayingPreviousSurahTooltip => 'Previous Surah';

  @override
  String get nowPlayingStopTooltip => 'Stop';

  @override
  String get overlayPermissionTitle => 'Show floating player?';

  @override
  String get overlayPermissionBody =>
      'Eslamy can show a small floating bubble over other apps so you can control playback without switching back. Enable it?';

  @override
  String get overlayPermissionAllow => 'Enable';

  @override
  String get overlayPermissionNotNow => 'Not now';

  @override
  String get mosqueLocatorTitle => 'Mosque Locator';

  @override
  String get mosqueLocatorDirections => 'Directions';

  @override
  String mosqueLocatorDistance(String distance) {
    return '$distance away';
  }

  @override
  String get mosqueLocatorEmpty => 'No mosques found nearby. Try again later.';

  @override
  String mosqueLocatorFailedWithError(String error) {
    return 'Couldn\'t load nearby mosques\n$error';
  }

  @override
  String get mosqueLocatorUnnamedMosque => 'Mosque';

  @override
  String get mosqueLocatorApproximateLocation =>
      'Showing results for your approximate location. Enable precise location for better results.';

  @override
  String get mosqueLocatorCouldNotOpenMaps => 'Couldn\'t open Maps';

  @override
  String get mosqueLocatorStaleCache =>
      'Couldn\'t refresh — showing previously saved results. Pull down to try again.';

  @override
  String get mosqueLocatorLocationDenied =>
      'Location permission is needed to find mosques near you.';

  @override
  String get mosqueLocatorLocationDeniedForever =>
      'Location access is turned off for Eslamy. Enable it in Settings to find nearby mosques.';

  @override
  String get mosqueLocatorLocationServicesOff =>
      'Turn on Location Services to find mosques near you.';

  @override
  String get mosqueLocatorOpenSettings => 'Open settings';

  @override
  String get mosqueLocatorUsingLastKnownLocation =>
      'Using your last known location. Distances may be approximate.';

  @override
  String get notificationChannelDailyWerd => 'Daily Wird';

  @override
  String get notificationChannelDailyWerdDescription =>
      'Daily reminder for your Wird';

  @override
  String get notificationChannelAdhan => 'Adhan';

  @override
  String get notificationChannelAdhanDescription =>
      'Call-to-prayer alert at each prayer time';

  @override
  String get notificationChannelQuranPlayback => 'Quran playback';

  @override
  String adhanNotificationTitle(String name) {
    return 'Adhan — $name';
  }

  @override
  String adhanNotificationBody(String name) {
    return 'It is time for $name prayer';
  }

  @override
  String get notificationFallbackTitle => 'Notification';

  @override
  String get errorConnectionTimeout =>
      'Connection timeout. Please check your internet connection.';

  @override
  String get errorRequestTimeout => 'Request timeout, try again later';

  @override
  String get errorResponseTimeout => 'Response timeout, try again later';

  @override
  String get errorUnauthorized => 'Unauthorized';

  @override
  String get errorForbidden => 'Forbidden';

  @override
  String get errorNotFound => 'Requested resource not found.';

  @override
  String get errorInternalServer => 'Internal server error';

  @override
  String get errorRateLimit => 'Rate limit exceeded, try again later';

  @override
  String get errorServerError => 'Server error. Please try again later.';

  @override
  String get errorRequestCancelled => 'Request was cancelled.';

  @override
  String get errorUnknown => 'An unexpected error occurred';

  @override
  String get errorNoInternet =>
      'No internet connection. Please check your network.';

  @override
  String errorRequestFailedWithStatus(String statusCode) {
    return 'Request failed with status: $statusCode';
  }

  @override
  String distanceMeters(int count) {
    return '$count m';
  }

  @override
  String distanceKilometers(String count) {
    return '$count km';
  }

  @override
  String surahNumberLabel(int number) {
    return 'Surah $number';
  }

  @override
  String pageNumberLabel(int number) {
    return 'Page $number';
  }

  @override
  String hizbNumberLabel(int number) {
    return 'Hizb $number';
  }

  @override
  String get dhikrSubhanAllah => 'SubhanAllah';

  @override
  String get dhikrAlhamdulillah => 'Alhamdulillah';

  @override
  String get dhikrAllahuAkbar => 'Allahu Akbar';

  @override
  String get dhikrLaIlahaIllaAllah => 'La ilaha illa Allah';

  @override
  String get dhikrAstaghfirullah => 'Astaghfirullah';

  @override
  String get dhikrCustom => 'Custom';

  @override
  String get tajweedHamzatUlWasl => 'Hamzat ul Wasl';

  @override
  String get tajweedSilent => 'Silent';

  @override
  String get tajweedLamShamsiyyah => 'Lam Shamsiyyah';

  @override
  String get tajweedMaddaNormal => 'Normal Prolongation: 2 Vowels';

  @override
  String get tajweedMaddaPermissible =>
      'Permissible Prolongation: 2, 4, 6 Vowels';

  @override
  String get tajweedMaddaNecessary => 'Necessary Prolongation: 6 Vowels';

  @override
  String get tajweedQalqalah => 'Qalqalah';

  @override
  String get tajweedMaddaObligatory => 'Obligatory Prolongation: 4-5 Vowels';

  @override
  String get tajweedIkhfaShafawi => 'Ikhfa\' Shafawi - With Meem';

  @override
  String get tajweedIkhfa => 'Ikhfa\'';

  @override
  String get tajweedIdghamShafawi => 'Idgham Shafawi - With Meem';

  @override
  String get tajweedIqlab => 'Iqlab';

  @override
  String get tajweedIdghamGhunnah => 'Idgham - With Ghunnah';

  @override
  String get tajweedIdghamNoGhunnah => 'Idgham - Without Ghunnah';

  @override
  String get tajweedIdghamMutajanisayn => 'Idgham - Mutajanisayn';

  @override
  String get tajweedIdghamMutaqaribayn => 'Idgham - Mutaqaribayn';

  @override
  String get tajweedGhunnah => 'Ghunnah: 2 Vowels';

  @override
  String get hadithBookBukhari => 'Sahih al-Bukhari';

  @override
  String get hadithBookMuslim => 'Sahih Muslim';

  @override
  String get hadithBookAbuDawud => 'Sunan Abu Dawud';

  @override
  String get hadithBookTirmidhi => 'Jami At-Tirmidhi';

  @override
  String get hadithBookNasai => 'Sunan an-Nasai';

  @override
  String get hadithBookIbnMajah => 'Sunan Ibn Majah';

  @override
  String get hadithBookMalik => 'Muwatta Malik';

  @override
  String get hadithBookNawawi => 'An-Nawawi\'s 40 Hadith';

  @override
  String get hadithBookQudsi => '40 Hadith Qudsi';

  @override
  String get reciterStyleMujawwadMelodic => 'Mujawwad (Melodic)';

  @override
  String get reciterStyleMurattalSlow => 'Murattal (Slow)';

  @override
  String get reciterStyleModern => 'Modern';

  @override
  String get reciterStyleTraditional => 'Traditional';

  @override
  String get reciterStyleMurattal => 'Murattal';

  @override
  String get azkarCategoryMorning => 'Morning Adhkar';

  @override
  String get azkarCategoryMorningDescription => 'Supplications for the morning';

  @override
  String get azkarCategoryEvening => 'Evening Adhkar';

  @override
  String get azkarCategoryEveningDescription => 'Supplications for the evening';

  @override
  String get azkarCategoryWudu => 'Wudu & Purification';

  @override
  String get azkarCategoryWuduDescription =>
      'Supplications for ablution and purification';

  @override
  String get azkarCategoryPrayer => 'During Prayer';

  @override
  String get azkarCategoryPrayerDescription =>
      'Supplications said during salah';

  @override
  String get azkarCategoryAfterPrayer => 'After Prayer';

  @override
  String get azkarCategoryAfterPrayerDescription =>
      'Dhikr and supplications after salah';

  @override
  String get azkarCategorySleep => 'Sleep';

  @override
  String get azkarCategorySleepDescription => 'Before sleeping and upon waking';

  @override
  String get azkarCategoryFood => 'Food & Drink';

  @override
  String get azkarCategoryFoodDescription => 'Before and after eating';

  @override
  String get azkarCategoryTravel => 'Travel';

  @override
  String get azkarCategoryTravelDescription => 'Supplications for journeys';

  @override
  String get azkarCategoryHome => 'Home';

  @override
  String get azkarCategoryHomeDescription => 'Entering and leaving the home';

  @override
  String get azkarCategoryMasjid => 'Masjid';

  @override
  String get azkarCategoryMasjidDescription =>
      'Entering and leaving the mosque';

  @override
  String get azkarCategoryDistress => 'Distress & Anxiety';

  @override
  String get azkarCategoryDistressDescription =>
      'Supplications during hardship';

  @override
  String get azkarCategoryForgiveness => 'Forgiveness';

  @override
  String get azkarCategoryForgivenessDescription =>
      'Seeking forgiveness from Allah';

  @override
  String get azkarCategoryIllness => 'Illness & Healing';

  @override
  String get azkarCategoryIllnessDescription => 'Supplications for the sick';

  @override
  String get azkarCategoryWeather => 'Weather';

  @override
  String get azkarCategoryWeatherDescription => 'Rain, thunder, and wind';

  @override
  String get azkarCategoryKnowledge => 'Knowledge';

  @override
  String get azkarCategoryKnowledgeDescription =>
      'Seeking beneficial knowledge';

  @override
  String get azkarCategoryParents => 'Parents';

  @override
  String get azkarCategoryParentsDescription => 'Supplications for parents';

  @override
  String get azkarCategoryGuidance => 'Guidance';

  @override
  String get azkarCategoryGuidanceDescription =>
      'Seeking guidance and direction';

  @override
  String get azkarCategoryGratitude => 'Gratitude';

  @override
  String get azkarCategoryGratitudeDescription => 'Thanking and praising Allah';

  @override
  String get azkarCategoryProtection => 'Protection';

  @override
  String get azkarCategoryProtectionDescription =>
      'Seeking refuge and protection';

  @override
  String get azkarCategoryDhikr => 'Dhikr';

  @override
  String get azkarCategoryDhikrDescription => 'General remembrance of Allah';

  @override
  String get azkarCategoryMarriage => 'Marriage & Family';

  @override
  String get azkarCategoryMarriageDescription =>
      'Supplications for marriage and family life';

  @override
  String get azkarCategoryHajj => 'Hajj & Umrah';

  @override
  String get azkarCategoryHajjDescription => 'Supplications for pilgrimage';

  @override
  String get azkarCategoryGrief => 'Grief & Loss';

  @override
  String get azkarCategoryGriefDescription =>
      'Supplications at times of loss and death';

  @override
  String get azkarCategoryChildren => 'Children';

  @override
  String get azkarCategoryChildrenDescription =>
      'Supplications for children and newborns';

  @override
  String get azkarCategoryBusiness => 'Business & Provision';

  @override
  String get azkarCategoryBusinessDescription =>
      'Supplications for livelihood and wealth';

  @override
  String get azkarCategoryNightPrayer => 'Night Prayer';

  @override
  String get azkarCategoryNightPrayerDescription =>
      'Supplications for tahajjud, witr and the night';

  @override
  String get azkarCategoryQuranRecitation => 'Quran Recitation';

  @override
  String get azkarCategoryQuranRecitationDescription =>
      'Supplications before and during Quran recitation';

  @override
  String get namesOfAllahTitle => 'Names of Allah';

  @override
  String get namesOfAllahHadith =>
      'The Prophet, peace be upon him, said: “Allah has ninety-nine names, one hundred less one; whoever enumerates them will enter Paradise.” (Al-Bukhari and Muslim)';

  @override
  String get namesOfAllahSourceNote =>
      'The list follows the narration of at-Tirmidhi (3507). Scholars consider the listing itself, not the hadith above, to be weakly attributed to the Prophet.';

  @override
  String get namesOfAllahSearchHint => 'Search a name or meaning';

  @override
  String get namesOfAllahNoResults => 'No matching names';

  @override
  String get zakatTitle => 'Zakat calculator';

  @override
  String get zakatIntro =>
      'Enter what you have owned for a full lunar year. Use the same currency everywhere.';

  @override
  String get zakatSectionPrices => 'Today’s prices per gram';

  @override
  String get zakatGoldPrice21 => 'Gold, 21 karat';

  @override
  String get zakatSilverPrice => 'Silver';

  @override
  String get zakatSectionMoney => 'Money and trade';

  @override
  String get zakatCash => 'Cash and bank savings';

  @override
  String get zakatTradeGoods => 'Goods for sale, at today’s price';

  @override
  String get zakatReceivables => 'Loans you expect back';

  @override
  String get zakatSectionMetals => 'Gold and silver, in grams';

  @override
  String get zakatGold24 => 'Gold, 24 karat';

  @override
  String get zakatGold21 => 'Gold, 21 karat';

  @override
  String get zakatGold18 => 'Gold, 18 karat';

  @override
  String get zakatSilverGrams => 'Silver';

  @override
  String get zakatJewelleryNote =>
      'Most scholars, and Dar al-Ifta in Egypt, hold that no zakat is due on jewellery a woman owns to wear. The Hanafi school requires it. Leave it out if you follow the first view.';

  @override
  String get zakatSectionDebts => 'Debts you owe';

  @override
  String get zakatDebts => 'Debts due now';

  @override
  String get zakatSectionNisab => 'Nisab, the minimum amount';

  @override
  String get zakatNisabGold21 => '85 g of 21 karat gold (Dar al-Ifta, Egypt)';

  @override
  String get zakatNisabGold24 => '85 g of pure gold, 24 karat';

  @override
  String get zakatNisabSilver => '595 g of silver';

  @override
  String get zakatDueLabel => 'Zakat due';

  @override
  String get zakatNetWealth => 'Wealth after debts';

  @override
  String get zakatNisabValue => 'Nisab today';

  @override
  String get zakatBelowNisab => 'Below the nisab, so no zakat is due.';

  @override
  String get zakatRateNote => '2.5% of the wealth after debts';

  @override
  String get zakatNeedGoldPrice => 'Enter the gold price to see the result.';

  @override
  String get zakatNeedSilverPrice =>
      'Enter the silver price to see the result.';

  @override
  String get zakatDisclaimer =>
      'This is an estimate. For crops, livestock, shares or a special case, ask a scholar.';

  @override
  String get zakatClear => 'Clear all';

  @override
  String get backupTitle => 'Backup';

  @override
  String get backupSettingsDescription =>
      'Save your data to a file or bring it back';

  @override
  String get privacyPolicyTitle => 'Privacy policy';

  @override
  String get privacyPolicyDescription =>
      'What the app uses, and what stays on your phone';

  @override
  String get backupSaveTitle => 'Save a copy';

  @override
  String get backupSaveBody =>
      'Your favorites, bookmarks, khatma, memorization, prayer log, streak, tasbih, reading position and settings go into one file. Keep it somewhere outside this phone, such as Google Drive.';

  @override
  String get backupSaveAction => 'Save backup file';

  @override
  String get backupRestoreTitle => 'Restore a copy';

  @override
  String get backupRestoreBody =>
      'Choose a backup file you saved earlier. Downloaded recitations are not in it and need to be downloaded again.';

  @override
  String get backupRestoreAction => 'Choose a file';

  @override
  String get backupConfirmTitle => 'Replace your current data?';

  @override
  String backupConfirmBody(String date) {
    return 'The data in the app now will be replaced with the copy from $date. This can’t be undone.';
  }

  @override
  String get backupConfirmAction => 'Replace';

  @override
  String get backupRestored => 'Your data is back';

  @override
  String get backupInvalidFile =>
      'This isn’t a backup file from this app, or it is damaged. Nothing was changed.';

  @override
  String get backupTooNew =>
      'This backup comes from a newer version of the app. Update the app, then try again.';

  @override
  String get backupFailed => 'Something went wrong. Your data was not changed.';

  @override
  String get reciterStyleMuallim => 'Mu\'allim (Teaching)';

  @override
  String surahNotRecordedByReciter(String surah) {
    return '$surah is not available by this reciter. Choose another surah or reciter.';
  }

  @override
  String reciterPartialSurahs(int count) {
    return 'From $count surahs';
  }

  @override
  String get offlineDownloadsTitle => 'Offline downloads';

  @override
  String get downloadSurahTooltip => 'Download for offline listening';

  @override
  String get downloadedSurahTooltip => 'Downloaded, plays without internet';

  @override
  String get downloadingSurahTooltip => 'Downloading, tap to cancel';

  @override
  String surahDownloadCompleted(String surah) {
    return '$surah is ready to play offline';
  }

  @override
  String surahDownloadFailed(String surah) {
    return 'Couldn\'t download $surah. Check your connection and try again.';
  }

  @override
  String get removeDownloadTitle => 'Remove download?';

  @override
  String removeDownloadMessage(String surah) {
    return '$surah will stream from the internet again.';
  }

  @override
  String get removeAction => 'Remove';

  @override
  String get offlineDownloadsEmpty =>
      'Nothing downloaded yet. Download surahs to listen to them without internet.';

  @override
  String offlineDownloadsSummary(int count, String size) {
    return '$count surahs · $size';
  }

  @override
  String get downloadAllSurahsAction => 'Download all surahs';

  @override
  String get downloadAllSurahsTitle => 'Download the whole Quran?';

  @override
  String downloadAllSurahsMessage(String reciter) {
    return 'All 114 surahs by $reciter will be saved on this device. This can take over 1 GB of storage and data, so a Wi-Fi connection is best.';
  }

  @override
  String get downloadAction => 'Download';

  @override
  String get cancelDownloadsAction => 'Cancel downloads';

  @override
  String downloadsPendingLabel(int count) {
    return '$count left to download';
  }

  @override
  String get deleteAllDownloadsTitle => 'Delete all downloads?';

  @override
  String deleteAllDownloadsMessage(String reciter) {
    return 'Every downloaded surah by $reciter will be removed from this device.';
  }

  @override
  String get deleteAllAction => 'Delete all';

  @override
  String downloadSurahsForReciterHint(String reciter) {
    return 'Pick surahs to save for $reciter';
  }

  @override
  String get prayerTrackerTitle => 'Prayer tracker';

  @override
  String get prayerTrackerToday => 'Today\'s prayers';

  @override
  String get prayerTrackerYesterday => 'Yesterday\'s prayers';

  @override
  String get prayerTrackerPickDay => 'Choose a day';

  @override
  String prayerTrackerStreak(int days) {
    return 'Complete days in a row: $days';
  }

  @override
  String get prayerStatusUnmarked => 'Record';

  @override
  String get prayerStatusPrayed => 'Prayed';

  @override
  String get prayerStatusJamaah => 'In congregation';

  @override
  String get prayerStatusMissed => 'Missed';

  @override
  String get prayerStatusMadeUp => 'Made up';

  @override
  String get prayerStatusExcused => 'Excused';

  @override
  String get prayerStatusClear => 'Clear';

  @override
  String get qadaTitle => 'Prayers to make up';

  @override
  String get qadaDescription =>
      'Each prayer you mark as missed is added here. You can also add older ones.';

  @override
  String get qadaNone => 'No recorded prayers to make up';

  @override
  String get qadaMadeUpOne => 'Made one up';

  @override
  String get qadaAddDays => 'Add missed days';

  @override
  String get qadaAddDaysHint =>
      'Number of days. All five prayers are added for each day.';

  @override
  String get qadaAddOne => 'Add a missed prayer';

  @override
  String get ramadanTitle => 'Ramadan timetable';

  @override
  String ramadanYearTitle(int year) {
    return 'Ramadan $year';
  }

  @override
  String ramadanDaysLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days to go',
      one: 'Starts tomorrow',
    );
    return '$_temp0';
  }

  @override
  String ramadanDayNumber(int day) {
    return 'Day $day of Ramadan';
  }

  @override
  String get ramadanUntilImsak => 'Until imsak';

  @override
  String get ramadanUntilIftar => 'Until iftar';

  @override
  String ramadanMomentAt(String name, String time) {
    return '$name at $time';
  }

  @override
  String get ramadanIftar => 'Iftar';

  @override
  String get ramadanImsak => 'Imsak';

  @override
  String get ramadanFinished => 'May Allah accept your fast. Eid Mubarak';

  @override
  String get ramadanDayColumn => 'Day';

  @override
  String get ramadanImsakSetting => 'Imsak before Fajr';

  @override
  String get ramadanImsakNote =>
      'Imsak is a precaution. The fast itself starts at Fajr.';

  @override
  String get ramadanImsakAtFajr => 'At Fajr';

  @override
  String get ramadanStartSetting => 'First day of Ramadan where you live';

  @override
  String get ramadanStartNote =>
      'Expected from the Umm al-Qura calendar. If your country sees the moon on another day, choose it here. This shifts Hijri dates across the app.';

  @override
  String get prayerNotificationsTitle => 'Prayer notifications';

  @override
  String get prayerNotificationsDescription =>
      'Adhan, reminders and an alert choice for each prayer.';

  @override
  String get prayerReminderTitle => 'Remind me before prayer';

  @override
  String get prayerReminderDescription =>
      'A notification shortly before each prayer\'s time.';

  @override
  String get prayerReminderOff => 'Off';

  @override
  String prayerReminderMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count minutes',
      one: '1 minute',
    );
    return '$_temp0';
  }

  @override
  String get prayerAlertPerPrayerTitle => 'Alert for each prayer';

  @override
  String get prayerAlertModeAdhan => 'Adhan';

  @override
  String get prayerAlertModeNotification => 'Notification only';

  @override
  String get prayerAlertModeOff => 'No alert';

  @override
  String get adhanSoundTitle => 'Adhan sound';

  @override
  String get adhanSoundDescription =>
      'Used for every prayer. You can choose a different one for any prayer below. A caller\'s voice is downloaded once, then works without internet.';

  @override
  String get adhanDownloadFailed =>
      'Couldn\'t download the adhan. Check your connection and try again.';

  @override
  String get adhanLengthFull => 'Full adhan';

  @override
  String get adhanLengthTakbeer => 'Takbeer only';

  @override
  String get adhanSoundSameAsOthers => 'Same as the other prayers';

  @override
  String adhanSoundForPrayer(String prayer) {
    return '$prayer adhan';
  }

  @override
  String get adhanDownloadPromptTitle => 'Adhan voices';

  @override
  String adhanDownloadPromptBody(int size) {
    return 'Download the callers\' adhans, so you can choose between them and they play without internet? It\'s about $size MB.';
  }

  @override
  String get adhanDownloadPromptAccept => 'Download';

  @override
  String get notificationChannelPrayer => 'Prayer times';

  @override
  String get notificationChannelPrayerDescription =>
      'Prayer time notification without the adhan sound';

  @override
  String get notificationChannelReminder => 'Prayer reminders';

  @override
  String get notificationChannelReminderDescription =>
      'Reminder shortly before each prayer';

  @override
  String get notificationChannelMessages => 'Messages';

  @override
  String get notificationChannelMessagesDescription =>
      'Messages sent by the app';

  @override
  String prayerReminderNotificationTitle(String name) {
    return '$name prayer is approaching';
  }

  @override
  String prayerReminderNotificationBody(String time) {
    return 'Adhan at $time';
  }

  @override
  String get exactAlarmsDisabledMessage =>
      'Alerts may arrive late and reminders are off, because the app isn\'t allowed to set exact alarms.';

  @override
  String get allowButton => 'Allow';

  @override
  String get changeReciterLabel => 'Change reciter';

  @override
  String get recentRecitersLabel => 'Recently used';

  @override
  String get allRecitersLabel => 'All reciters';

  @override
  String get rewindTenSecondsTooltip => 'Back 10 seconds';

  @override
  String get forwardTenSecondsTooltip => 'Forward 10 seconds';

  @override
  String get continueListeningTitle => 'Continue listening';

  @override
  String continueListeningAyah(int ayah) {
    return 'Ayah $ayah';
  }

  @override
  String get sleepTimerTitle => 'Sleep timer';

  @override
  String sleepTimerMinutes(int minutes) {
    return '$minutes minutes';
  }

  @override
  String sleepTimerMinutesShort(int minutes) {
    return '$minutes min';
  }

  @override
  String get sleepTimerEndOfSurah => 'At the end of the surah';

  @override
  String get sleepTimerEndOfRange => 'At the end of the selected ayahs';

  @override
  String get sleepTimerEndShort => 'At the end';

  @override
  String get sleepTimerOff => 'Turn off timer';

  @override
  String get playbackSpeedTitle => 'Recitation speed';

  @override
  String get playbackSpeedNormal => 'Normal';

  @override
  String get addFavoriteReciterTooltip => 'Add to favorite reciters';

  @override
  String get removeFavoriteReciterTooltip => 'Remove from favorite reciters';

  @override
  String get repeatLabel => 'Repeat';

  @override
  String get repeatSurahTitle => 'Repeat the surah';

  @override
  String get repeatRangeTitle => 'Repeat the selected ayahs';

  @override
  String get repeatOff => 'Don\'t repeat';

  @override
  String repeatTimes(int times) {
    String _temp0 = intl.Intl.pluralLogic(
      times,
      locale: localeName,
      other: '$times more times',
      two: 'Twice more',
      one: 'Once more',
    );
    return '$_temp0';
  }

  @override
  String repeatTimesShort(int times) {
    return '$times×';
  }

  @override
  String get repeatForever => 'Keep repeating';

  @override
  String get repeatForeverShort => 'Always';

  @override
  String get sheikhsTitle => 'Sheikhs';

  @override
  String sheikhRecordingsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count recitations',
      one: '1 recitation',
    );
    return '$_temp0';
  }

  @override
  String get sheikhRecordingsTitle => 'Recitations';

  @override
  String get sheikhSurahsTitle => 'Surahs';

  @override
  String playSurahTooltip(String surah) {
    return 'Play $surah';
  }

  @override
  String pauseSurahTooltip(String surah) {
    return 'Pause $surah';
  }

  @override
  String sheikhSurahsAvailable(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count surahs',
      one: '1 surah',
    );
    return '$_temp0';
  }

  @override
  String get quranRadioTitle => 'Holy Quran Radio';

  @override
  String get quranRadioDescription => 'Live from Cairo, on the Maspero website';

  @override
  String get quranRadioCouldNotOpen => 'Could not open the live page';

  @override
  String get stopAtSurahEnd => 'Stop at the end of the surah';

  @override
  String get stopAtSurahEndHint => 'Doesn\'t go on to the next surah';

  @override
  String get stopAtSurahEndShort => 'Then stop';
}
