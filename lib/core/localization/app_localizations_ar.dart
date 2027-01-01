// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get appTitle => 'إسلامي';

  @override
  String get retry => 'إعادة المحاولة';

  @override
  String get cancel => 'إلغاء';

  @override
  String get ok => 'حسنًا';

  @override
  String get errorPageTitle => 'خطأ';

  @override
  String get errorOccurredTitle => 'حدث خطأ';

  @override
  String get somethingWentWrongGeneric => 'حدث خطأ ما';

  @override
  String get goBack => 'رجوع';

  @override
  String get goHome => 'الصفحة الرئيسية';

  @override
  String get noNetworkTitle => 'لا يوجد اتصال بالإنترنت';

  @override
  String get noNetworkMessage => 'يُرجى الاتصال بالإنترنت والمحاولة مرة أخرى.';

  @override
  String get noNetworkContinueOffline => 'متابعة بدون إنترنت';

  @override
  String get settingsTitle => 'الإعدادات';

  @override
  String get sectionAppearance => 'المظهر';

  @override
  String get themeSystem => 'النظام';

  @override
  String get themeLight => 'فاتح';

  @override
  String get themeDark => 'داكن';

  @override
  String get sectionLanguage => 'اللغة';

  @override
  String get languageEnglish => 'الإنجليزية';

  @override
  String get languageArabic => 'العربية';

  @override
  String get languageItalian => 'الإيطالية';

  @override
  String get sectionTextSize => 'حجم الخط';

  @override
  String get textSizeDescription =>
      'اضبط حجم الخط في جميع أنحاء التطبيق. 0 هو الحجم الافتراضي.';

  @override
  String get sectionDailyWerdTime => 'وقت الورد اليومي';

  @override
  String get pickTime => 'اختر الوقت';

  @override
  String get scheduleButton => 'جدولة';

  @override
  String get werdTimeSavedAndScheduled => 'تم حفظ وقت الورد وجدولته';

  @override
  String get reminderScheduled => 'تمت جدولة التذكير';

  @override
  String get notificationsDisabledMessage =>
      'الإشعارات معطّلة. فعّلها من إعدادات النظام.';

  @override
  String get testNowButton => 'اختبار الآن';

  @override
  String get testNotificationTitle => 'إشعار تجريبي';

  @override
  String get testNotificationBody => 'إذا رأيت هذا، فإن الإشعارات تعمل';

  @override
  String get homeGreetingAssalamuAlaikum => 'السلام عليكم';

  @override
  String get homeWelcomeBack => 'أهلاً بعودتك';

  @override
  String get tabSurah => 'سورة';

  @override
  String get tabPara => 'جزء';

  @override
  String get tabPage => 'صفحة';

  @override
  String get tabHizb => 'حزب';

  @override
  String get quranOriginMeccan => 'مكية';

  @override
  String get quranOriginMedinian => 'مدنية';

  @override
  String versesCountCaps(int count) {
    return '$count آية';
  }

  @override
  String get streakStatLabel => 'التتابع';

  @override
  String get streakDetailTitle => 'تتابع القراءة';

  @override
  String get streakExplanationBody =>
      'يحسب التتابع الأيام المتتالية التي فتحت فيها تطبيق إسلامي. عد يوميًا للحفاظ عليه.';

  @override
  String get memorizedStatLabel => 'المحفوظ';

  @override
  String streakDaysShort(num count) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.compact(
      locale: localeName,
    );
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString يوم',
      many: '$countString يومًا',
      few: '$countString أيام',
      two: 'يومان',
      one: 'يوم واحد',
      zero: '0 يوم',
    );
    return '$_temp0';
  }

  @override
  String memorizedOutOfTotal(int count, int total) {
    return '$count / $total';
  }

  @override
  String get qiblaDirectionTooltip => 'اتجاه القبلة';

  @override
  String get homeHighlightAyahOfDayTitle => 'آية اليوم';

  @override
  String get homeHighlightAyahOfDayError => 'تعذّر تحميل آية اليوم';

  @override
  String homeHighlightSurahAyahLabel(String surah, int ayah) {
    return '$surah · الآية $ayah';
  }

  @override
  String get homeHighlightContinueReadingTitle => 'متابعة القراءة';

  @override
  String get homeHighlightContinueReadingEmpty => 'لم تبدأ القراءة بعد';

  @override
  String get homeHighlightContinueReadingCta => 'متابعة';

  @override
  String homeHighlightAyahPageLabel(int ayah, int page) {
    return 'الآية $ayah · الصفحة $page';
  }

  @override
  String get homeHighlightDuaOfDayTitle => 'دعاء اليوم';

  @override
  String get homeHighlightDuaOfDayError => 'تعذّر تحميل دعاء اليوم';

  @override
  String get widgetNextPrayerTitle => 'الصلاة القادمة';

  @override
  String widgetTimeLeft(String time) {
    return 'باقي $time';
  }

  @override
  String get widgetAddToHomeScreen => 'إضافة إلى الشاشة الرئيسية';

  @override
  String get widgetAddPrayerTimes => 'مواقيت الصلاة';

  @override
  String get widgetAddRotating => 'متنوّع';

  @override
  String get widgetAddNote =>
      'اضغط على السهمين في أي أداة للتنقل بين ما تفعّله بالأسفل. «مواقيت الصلاة» تبدأ دائمًا بالصلوات، و«متنوّع» تتنقل وحدها أيضًا حسب المدة التي تختارها بالأسفل.';

  @override
  String get widgetTurnTitle => 'التقليب التلقائي';

  @override
  String get widgetTurnDescription =>
      'كم يبقى كل عنصر في أداة «متنوّع» قبل الانتقال إلى التالي.';

  @override
  String widgetTurnSeconds(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ثانية',
      few: '$count ثوانٍ',
    );
    return '$_temp0';
  }

  @override
  String get widgetTurnMinute => 'دقيقة';

  @override
  String get widgetTurnOff => 'إيقاف';

  @override
  String get widgetHijriDateTitle => 'التاريخ الهجري اليوم';

  @override
  String get sectionHomeWidget => 'أداة الشاشة الرئيسية';

  @override
  String get homeWidgetDescription => 'اختر ما يظهر في أداة الشاشة الرئيسية';

  @override
  String get widgetCustomizationIntro =>
      'فعّل أو عطّل العناصر للتحكم فيما يظهر بالتناوب في أداة الشاشة الرئيسية. المعاينة أدناه تطابق ما سيظهر هناك.';

  @override
  String get widgetCustomizationMinimumOneRequired =>
      'أبقِ عنصرًا واحدًا على الأقل مفعّلاً.';

  @override
  String get widgetCustomizationLockScreenNote =>
      'أدوات شاشة القفل التي تضيفها بنفسك تعرض دائمًا موضوعًا واحدًا ولا تتأثر بهذا الإعداد.';

  @override
  String get favoritesTitle => 'المفضلة';

  @override
  String get bookmarkedHadiths => 'الأحاديث المحفوظة';

  @override
  String hadithsSavedCount(num count) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.compact(
      locale: localeName,
    );
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString حديث محفوظ',
      many: '$countString حديثًا محفوظًا',
      few: '$countString أحاديث محفوظة',
      two: 'حديثان محفوظان',
      one: 'حديث واحد محفوظ',
      zero: 'لا أحاديث محفوظة',
    );
    return '$_temp0';
  }

  @override
  String get bookmarkedQuran => 'سور القرآن المحفوظة';

  @override
  String surahsSavedCount(num count) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.compact(
      locale: localeName,
    );
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString سورة محفوظة',
      many: '$countString سورة محفوظة',
      few: '$countString سور محفوظة',
      two: 'سورتان محفوظتان',
      one: 'سورة واحدة محفوظة',
      zero: 'لا سور محفوظة',
    );
    return '$_temp0';
  }

  @override
  String get noQuranFavoritesYetBody =>
      'اضغط على أيقونة القلب أثناء الاستماع إلى سورة\nوستظهر هنا';

  @override
  String get failedToLoadFavorites => 'فشل تحميل المفضلة';

  @override
  String get noFavoritesYetTitle => 'لا توجد مفضلة بعد';

  @override
  String get noFavoritesYetBody => 'ابدأ بحفظ الأحاديث التي تحبها\nوستظهر هنا';

  @override
  String get removedFromFavorites => 'تمت الإزالة من المفضلة';

  @override
  String get addedToFavorites => 'تمت الإضافة إلى المفضلة';

  @override
  String get clearAllFavoritesTitle => 'حذف كل المفضلة';

  @override
  String get clearAllFavoritesBody =>
      'هل أنت متأكد أنك تريد إزالة جميع الأحاديث المفضلة؟ لا يمكن التراجع عن هذا الإجراء.';

  @override
  String get clearAllButton => 'حذف الكل';

  @override
  String get allFavoritesCleared => 'تم حذف كل المفضلة';

  @override
  String get justNow => 'الآن';

  @override
  String daysAgo(num count) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.compact(
      locale: localeName,
    );
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'منذ $countString يوم',
      many: 'منذ $countString يومًا',
      few: 'منذ $countString أيام',
      two: 'منذ يومين',
      one: 'منذ يوم واحد',
      zero: 'الآن',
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
      other: 'منذ $countString ساعة',
      many: 'منذ $countString ساعة',
      few: 'منذ $countString ساعات',
      two: 'منذ ساعتين',
      one: 'منذ ساعة واحدة',
      zero: 'الآن',
    );
    return '$_temp0';
  }

  @override
  String get hadithCollectionTitle => 'مجموعة الأحاديث';

  @override
  String searchBookHint(String bookName) {
    return 'ابحث في $bookName…';
  }

  @override
  String downloadingBookForOffline(String bookName) {
    return 'جارٍ تنزيل $bookName للاستخدام دون اتصال…';
  }

  @override
  String failedToDownloadWithError(String error) {
    return 'فشل التنزيل\n$error';
  }

  @override
  String get noHadithsMatchSearch => 'لا توجد أحاديث مطابقة لبحثك';

  @override
  String narratedBy(String narrator) {
    return 'رواه $narrator';
  }

  @override
  String get sharedFromEslamy => 'مشاركة من إسلامي';

  @override
  String get preparingShare => 'جارٍ التحضير…';

  @override
  String get shareAsImage => 'مشاركة كصورة';

  @override
  String get hifzTrackerTitle => 'متتبع الحفظ';

  @override
  String get setReviewReminderTooltip => 'ضبط تذكير المراجعة';

  @override
  String failedToLoadSurahsWithError(String error) {
    return 'فشل تحميل السور\n$error';
  }

  @override
  String noSurahsMatchQuery(String query) {
    return 'لا توجد سور تطابق \"$query\"';
  }

  @override
  String noItemsMatchQuery(String label, String query) {
    return 'لا يوجد $label يطابق \"$query\"';
  }

  @override
  String juzNumberLabel(int number) {
    return 'الجزء $number';
  }

  @override
  String startsAtSurahAyah(String surahName, int surah, int ayah) {
    return 'يبدأ من $surahName $surah:$ayah';
  }

  @override
  String get loadingEllipsis => 'جارٍ التحميل…';

  @override
  String versesCount(num count) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.compact(
      locale: localeName,
    );
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString آية',
      many: '$countString آية',
      few: '$countString آيات',
      two: 'آيتان',
      one: 'آية واحدة',
      zero: '0 آية',
    );
    return '$_temp0';
  }

  @override
  String get hifzReviewNotificationTitle => 'مراجعة الحفظ';

  @override
  String get hifzReviewNotificationBody => 'حان وقت مراجعة ما حفظته';

  @override
  String get dailyReviewReminderScheduled => 'تمت جدولة تذكير المراجعة اليومي';

  @override
  String get prayerTimesTitle => 'مواقيت الصلاة';

  @override
  String get prayerFajr => 'الفجر';

  @override
  String get prayerSunrise => 'الشروق';

  @override
  String get prayerDhuhr => 'الظهر';

  @override
  String get prayerAsr => 'العصر';

  @override
  String get prayerMaghrib => 'المغرب';

  @override
  String get prayerIsha => 'العشاء';

  @override
  String get amLabel => 'ص';

  @override
  String get pmLabel => 'م';

  @override
  String failedToLoadPrayerTimesWithError(String error) {
    return 'فشل تحميل مواقيت الصلاة\n$error';
  }

  @override
  String get showingCairoFallback =>
      'يتم عرض مواقيت القاهرة (افتراضي). فعّل الموقع لعرض مواقيت دقيقة.';

  @override
  String get enableButton => 'تفعيل';

  @override
  String get prayerTimesLocationUnavailable =>
      'تعذّر تحديد موقعك. شغّل خدمة الموقع ثم أعد المحاولة.';

  @override
  String get findQiblaDirection => 'تحديد اتجاه القبلة';

  @override
  String get qiblaDirectionTitle => 'اتجاه القبلة';

  @override
  String qiblaUnavailableWithError(String error) {
    return 'تعذّر تحديد اتجاه القبلة\n$error';
  }

  @override
  String get waitingForCompassSensor =>
      'بانتظار حساس البوصلة…\n(غير متوفر في جميع أجهزة المحاكاة)';

  @override
  String get noCompassSensor => 'هذا الجهاز لا يحتوي على حساس بوصلة.';

  @override
  String get facingQibla => 'متجه نحو القبلة ✓';

  @override
  String get rotateToAlign => 'أدر الجهاز للمحاذاة';

  @override
  String qiblaBearingHeading(String bearing, String heading) {
    return 'اتجاه القبلة: $bearing°  ·  الاتجاه الحالي: $heading°';
  }

  @override
  String get allPrayersDoneLabel => 'انتهت جميع الصلوات';

  @override
  String get nextPrayerLabel => 'الصلاة القادمة';

  @override
  String get fajrResumesAfterMidnight => 'يُستأنف الفجر بعد منتصف الليل';

  @override
  String get couldntLoadPrayerTimes => 'تعذّر تحميل مواقيت الصلاة';

  @override
  String get countdownNow => 'الآن';

  @override
  String countdownHoursMinutes(int h, int m) {
    return 'خلال $h س $m د';
  }

  @override
  String countdownMinutes(int m) {
    return 'خلال $m د';
  }

  @override
  String get quranChaptersTitle => 'سور القرآن';

  @override
  String get pauseAudioTooltip => 'إيقاف الصوت مؤقتًا';

  @override
  String get stopAudioTooltip => 'إيقاف الصوت';

  @override
  String get loadingAudio => 'جارٍ تحميل الصوت...';

  @override
  String playingChapterWithReciter(String name) {
    return 'تشغيل السورة بصوت القارئ: $name';
  }

  @override
  String realAudioNotAvailableReciter(String name) {
    return 'الصوت الأصلي غير متاح، يتم تشغيل صوت تجريبي. القارئ: $name';
  }

  @override
  String audioPlaybackErrorWithError(String error) {
    return 'خطأ في تشغيل الصوت: $error';
  }

  @override
  String playingChapterNumberAudio(int number) {
    return 'جارٍ تشغيل صوت السورة $number';
  }

  @override
  String get failedToPlayAudioRetry => 'فشل تشغيل الصوت. حاول مرة أخرى.';

  @override
  String get retryAction => 'إعادة المحاولة';

  @override
  String autoAdvancingToChapter(int number, String name) {
    return 'الانتقال تلقائيًا إلى السورة $number: $name';
  }

  @override
  String get allChaptersCompleted => 'اكتملت جميع السور!';

  @override
  String chapterNumberAudioLabel(int number) {
    return 'صوت السورة $number';
  }

  @override
  String get audioPlayerLabel => 'مشغل الصوت';

  @override
  String get failedToLoadChapters => 'فشل تحميل السور';

  @override
  String versesCountRevelationType(int count, String type) {
    return '$count آية • $type';
  }

  @override
  String get playAudioTooltip => 'تشغيل الصوت';

  @override
  String chapterWithNameTitle(int number, String name) {
    return 'السورة $number: $name';
  }

  @override
  String get pauseChapterAudioTooltip => 'إيقاف صوت السورة مؤقتًا';

  @override
  String get playChapterAudioTooltip => 'تشغيل صوت السورة';

  @override
  String get loadingChapterAudio => 'جارٍ تحميل صوت السورة...';

  @override
  String get chapterAudioStartedPlaying => 'بدأ تشغيل صوت السورة';

  @override
  String get failedToPlayChapterAudioRetry =>
      'فشل تشغيل صوت السورة. حاول مرة أخرى.';

  @override
  String get chapterAudioLabel => 'صوت السورة';

  @override
  String get failedToLoadChapter => 'فشل تحميل السورة';

  @override
  String get playAudioLabel => 'تشغيل الصوت';

  @override
  String get tafseerLabel => 'التفسير';

  @override
  String chapterVerseTitle(int chapter, int verse) {
    return 'السورة $chapter، الآية $verse';
  }

  @override
  String playingWithReciter(String name) {
    return 'التشغيل بصوت القارئ: $name';
  }

  @override
  String get audioStartedPlaying => 'بدأ تشغيل الصوت';

  @override
  String get audioRecitationLabel => 'التلاوة الصوتية';

  @override
  String get tapPlayToLoadAudio => 'اضغط تشغيل لتحميل الصوت';

  @override
  String get toggleTajweedColoringTooltip => 'تبديل تلوين التجويد';

  @override
  String get tajweedLegendTitle => 'مفتاح أحكام التجويد';

  @override
  String get tajweedLegendSubtitle =>
      'اضغط على أي حرف ملوّن في النص لمعرفة حكمه. الألوان مطابقة لهذا المفتاح.';

  @override
  String get repeatPracticeLabel => 'التكرار للتدريب';

  @override
  String get tafseerInterpretationLabel => 'التفسير';

  @override
  String get noTafseerAvailable => 'لا يوجد تفسير متاح لهذه الآية.';

  @override
  String get tafseerMuyassarLabel => 'التفسير الميسر';

  @override
  String get failedToLoadTafseer => 'فشل تحميل التفسير';

  @override
  String get quranReciterLabel => 'قارئ القرآن';

  @override
  String get selectReciterPlaceholder => 'اختر القارئ';

  @override
  String get activeForAudioLabel => 'مفعّل للصوت';

  @override
  String get chooseReciterTitle => 'اختر القارئ';

  @override
  String get searchReciterHint => 'ابحث عن القارئ بالاسم';

  @override
  String get noRecitersFound => 'لا يوجد قراء مطابقون';

  @override
  String get openAyahRangePlayerTooltip => 'تشغيل السورة كاملة أو نطاق آيات';

  @override
  String get playFullSurahLabel => 'السورة كاملة';

  @override
  String get playAyahRangeLabel => 'نطاق آيات';

  @override
  String ayahRangeSummary(int from, int to, int count) {
    return 'الآيات $from–$to • $count آية';
  }

  @override
  String fromAyahLabel(int ayah) {
    return 'من الآية $ayah';
  }

  @override
  String toAyahLabel(int ayah) {
    return 'إلى الآية $ayah';
  }

  @override
  String get reciterRangeFallbackNotice =>
      'لا تتوفر لهذا القارئ تسجيلات منفصلة لكل آية، لذا سيتم تشغيل صوت السورة كاملة بدلاً من ذلك.';

  @override
  String get reciterRangeUnavailableNotice =>
      'لا تتوفر لهذا القارئ تسجيلات منفصلة لكل آية، لذا لا يمكن اختيار نطاق آيات. يُرجى اختيار قارئ آخر.';

  @override
  String nowPlayingRangeSubtitle(int ayah, int from, int to) {
    return 'الآية $ayah • النطاق $from–$to';
  }

  @override
  String get nowPlayingPreviousAyahTooltip => 'الآية السابقة';

  @override
  String get nowPlayingNextAyahTooltip => 'الآية التالية';

  @override
  String mushafPageLabel(int page) {
    return 'صفحة $page';
  }

  @override
  String mushafJuzLabel(int juz) {
    return 'جزء $juz';
  }

  @override
  String get mushafPreviousPageTooltip => 'الصفحة السابقة';

  @override
  String get mushafNextPageTooltip => 'الصفحة التالية';

  @override
  String get jumpToPageTitle => 'الذهاب إلى صفحة';

  @override
  String get fromAyahFieldLabel => 'من آية';

  @override
  String get toAyahFieldLabel => 'إلى آية';

  @override
  String get pageNumberHint => 'رقم الصفحة';

  @override
  String get pageNotInThisSurah => 'هذه الصفحة ليست ضمن هذه السورة';

  @override
  String get splashTagline => 'رفيقك للقرآن والصلاة\nوالعبادة اليومية';

  @override
  String get dayStreakSingle => 'يوم واحد متتابع';

  @override
  String dayStreakCount(int count) {
    return '$count يوم متتابع';
  }

  @override
  String genericErrorWithMessage(String message) {
    return 'خطأ: $message';
  }

  @override
  String get adhanAlertsTitle => 'تنبيهات الأذان';

  @override
  String get adhanAlertsDescription =>
      'احصل على إشعار عند كل صلاة من الصلوات الخمس.';

  @override
  String get enabledLabel => 'مفعّل';

  @override
  String get stopTooltip => 'إيقاف';

  @override
  String get previewTooltip => 'معاينة';

  @override
  String get tasbihCounterTitle => 'عداد التسبيح';

  @override
  String get resetTooltip => 'إعادة الضبط';

  @override
  String get targetReached => 'تم بلوغ الهدف ✓';

  @override
  String targetLabel(int target) {
    return 'الهدف: $target';
  }

  @override
  String get tapCircleHint => 'اضغط على الدائرة للعد. يُحفظ تقدمك تلقائيًا.';

  @override
  String get addCustomDhikrTitle => 'إضافة ذكر مخصص';

  @override
  String get customDhikrTextLabel => 'الذكر أو الدعاء';

  @override
  String get customDhikrTargetLabel => 'عدد الهدف';

  @override
  String get customDhikrTextRequired => 'أدخل ذكرًا أو دعاءً';

  @override
  String get customDhikrTargetInvalid => 'أدخل هدفًا أكبر من 0';

  @override
  String get addButton => 'إضافة';

  @override
  String get duasAzkarTitle => 'الأدعية والأذكار';

  @override
  String couldNotLoadAzkarWithError(String error) {
    return 'تعذّر تحميل الأذكار\n$error';
  }

  @override
  String couldNotLoadSectionWithError(String error) {
    return 'تعذّر تحميل هذا القسم\n$error';
  }

  @override
  String get hijriCalendarTitle => 'التقويم الهجري';

  @override
  String get todayLabelCaps => 'اليوم';

  @override
  String hijriDateAh(int day, String month, int year) {
    return '$day $month $year هـ';
  }

  @override
  String get hijriMonthMuharram => 'محرم';

  @override
  String get hijriMonthSafar => 'صفر';

  @override
  String get hijriMonthRabiAlAwwal => 'ربيع الأول';

  @override
  String get hijriMonthRabiAlThani => 'ربيع الآخر';

  @override
  String get hijriMonthJumadaAlAwwal => 'جمادى الأولى';

  @override
  String get hijriMonthJumadaAlThani => 'جمادى الآخرة';

  @override
  String get hijriMonthRajab => 'رجب';

  @override
  String get hijriMonthShaban => 'شعبان';

  @override
  String get hijriMonthRamadan => 'رمضان';

  @override
  String get hijriMonthShawwal => 'شوال';

  @override
  String get hijriMonthDhuAlQidah => 'ذو القعدة';

  @override
  String get hijriMonthDhuAlHijjah => 'ذو الحجة';

  @override
  String get upcomingLabel => 'المناسبات القادمة';

  @override
  String get loadingUpcomingOccasions => 'جارٍ تحميل المناسبات القادمة…';

  @override
  String get noUpcomingOccasions => 'لا توجد مناسبات قادمة.';

  @override
  String get todayCountdown => 'اليوم';

  @override
  String get tomorrowCountdown => 'غدًا';

  @override
  String inDaysCountdown(int days) {
    return 'خلال $days يوم';
  }

  @override
  String get monthJanuary => 'يناير';

  @override
  String get monthFebruary => 'فبراير';

  @override
  String get monthMarch => 'مارس';

  @override
  String get monthApril => 'أبريل';

  @override
  String get monthMay => 'مايو';

  @override
  String get monthJune => 'يونيو';

  @override
  String get monthJuly => 'يوليو';

  @override
  String get monthAugust => 'أغسطس';

  @override
  String get monthSeptember => 'سبتمبر';

  @override
  String get monthOctober => 'أكتوبر';

  @override
  String get monthNovember => 'نوفمبر';

  @override
  String get monthDecember => 'ديسمبر';

  @override
  String get weekdaySun => 'ح';

  @override
  String get weekdayMon => 'ن';

  @override
  String get weekdayTue => 'ث';

  @override
  String get weekdayWed => 'ر';

  @override
  String get weekdayThu => 'خ';

  @override
  String get weekdayFri => 'ج';

  @override
  String get weekdaySat => 'س';

  @override
  String get chooseTranslationTitle => 'اختر الترجمة';

  @override
  String get searchLanguageHint => 'ابحث عن لغة…';

  @override
  String couldNotLoadLanguagesWithError(String error) {
    return 'تعذّر تحميل اللغات\n$error';
  }

  @override
  String get drawerSectionWorship => 'العبادات';

  @override
  String get drawerSectionQuranStudy => 'القرآن والدراسة';

  @override
  String get digitalMushaf => 'المصحف الرقمي';

  @override
  String get quranTafseerTitle => 'تفسير القرآن';

  @override
  String get ayahSearchTitle => 'البحث في الآيات';

  @override
  String get ayahSearchHint => 'كلمات من الآية، أو 2:255';

  @override
  String get ayahSearchIntro => 'اكتب كلمات من الآية، بالتشكيل أو من غيره.';

  @override
  String ayahSearchFor(String query) {
    return 'ابحث عن «$query» في الآيات';
  }

  @override
  String ayahSearchResults(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count آية',
      few: '$count آيات',
      two: 'آيتان',
      one: 'آية واحدة',
    );
    return '$_temp0';
  }

  @override
  String ayahSearchNoResults(String query) {
    return 'لا توجد آية تطابق «$query»';
  }

  @override
  String ayahReference(String surah, int ayah) {
    return '$surah، آية $ayah';
  }

  @override
  String get ayahBookmarksTitle => 'الآيات المحفوظة';

  @override
  String get ayahBookmarksEmpty => 'افتح أي آية واضغط على العلامة لحفظها هنا.';

  @override
  String get addAyahBookmarkTooltip => 'حفظ علامة عند الآية';

  @override
  String get removeAyahBookmarkTooltip => 'إزالة العلامة';

  @override
  String get ayahBookmarkAdded => 'تم حفظ علامة عند الآية';

  @override
  String get ayahBookmarkRemoved => 'تمت إزالة العلامة';

  @override
  String get khatmaTitle => 'الختمة';

  @override
  String get khatmaIntro =>
      'اختم القرآن في المدة التي تختارها. لك ورد كل يوم، وإذا فاتك يوم يُعاد توزيع الباقي.';

  @override
  String get khatmaDurationLabel => 'أختم خلال';

  @override
  String khatmaDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count يومًا',
      few: '$count أيام',
      two: 'يومان',
      one: 'يوم واحد',
    );
    return '$_temp0';
  }

  @override
  String khatmaPages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count صفحة',
      few: '$count صفحات',
      two: 'صفحتان',
      one: 'صفحة واحدة',
    );
    return '$_temp0';
  }

  @override
  String khatmaPagesPerDay(String pages) {
    return 'نحو $pages في اليوم';
  }

  @override
  String get khatmaCustomDays => 'مدة أخرى';

  @override
  String get khatmaCustomDaysTitle => 'عدد الأيام';

  @override
  String get khatmaStart => 'ابدأ الختمة';

  @override
  String get khatmaTodayTitle => 'ورد اليوم';

  @override
  String khatmaPageRange(int from, int to) {
    return 'من صفحة $from إلى صفحة $to';
  }

  @override
  String get khatmaRead => 'اقرأ ورد اليوم';

  @override
  String get khatmaContinue => 'أكمل القراءة';

  @override
  String get khatmaReadMore => 'اقرأ زيادة';

  @override
  String get khatmaTodayDone => 'أتممت ورد اليوم';

  @override
  String khatmaProgress(int done, int total) {
    return '$done من $total صفحة';
  }

  @override
  String khatmaDaysLeft(int count) {
    return 'الأيام الباقية: $count';
  }

  @override
  String get khatmaOverdue => 'انتهت المدة التي اخترتها. أكمل بنفس المعدل.';

  @override
  String get khatmaSetPage => 'وصلت إلى صفحة أخرى';

  @override
  String get khatmaSetPageTitle => 'آخر صفحة أتممتها';

  @override
  String get khatmaReminder => 'التذكير اليومي';

  @override
  String get khatmaReminderOff => 'غير محدد';

  @override
  String get khatmaCancel => 'إنهاء هذه الختمة';

  @override
  String get khatmaCancelConfirm => 'سيُحذف تقدمك في هذه الختمة.';

  @override
  String get khatmaFinishPart => 'أتممت القراءة';

  @override
  String get khatmaFinished => 'ختمت القرآن، تقبل الله منك.';

  @override
  String khatmaCompletedCount(int count) {
    return 'الختمات المكتملة: $count';
  }

  @override
  String get khatmaHomeEmpty => 'حدد وردًا يوميًا واختم القرآن';

  @override
  String hifzAyahsProgress(int done, int total) {
    return 'تم حفظ $done من $total آية';
  }

  @override
  String hifzSurahAyahs(int done, int total) {
    return '$done من $total آية';
  }

  @override
  String get hifzSelectRange => 'تحديد آيات محفوظة من … إلى …';

  @override
  String get hifzRemoveSurahTitle => 'إزالة هذه السورة؟';

  @override
  String get hifzRemoveSurahBody =>
      'ستُحذف الآيات المحفوظة منها ومواعيد مراجعتها.';

  @override
  String get hifzRemoveAction => 'إزالة';

  @override
  String get hifzReviewTitle => 'مراجعة اليوم';

  @override
  String hifzReviewDue(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مقطعًا للمراجعة',
      few: '$count مقاطع للمراجعة',
      two: 'مقطعان للمراجعة',
      one: 'مقطع واحد للمراجعة',
    );
    return '$_temp0';
  }

  @override
  String get hifzReviewNone => 'لا توجد مراجعة اليوم';

  @override
  String hifzReviewNext(String date) {
    return 'المراجعة القادمة: $date';
  }

  @override
  String get hifzReviewHelp => 'اقرأ من حفظك، ثم أظهر النص لتتأكد.';

  @override
  String hifzReviewAyahs(String ranges, int page) {
    return 'الآيات $ranges • صفحة $page';
  }

  @override
  String get hifzShowText => 'إظهار النص';

  @override
  String get hifzHideText => 'إخفاء النص';

  @override
  String get hifzRemembered => 'متقن';

  @override
  String get hifzForgot => 'يحتاج تثبيتًا';

  @override
  String get quranTextCredit => 'نص القرآن: مشروع تنزيل (tanzil.net)';

  @override
  String get hifzProgress => 'تقدّم الحفظ';

  @override
  String get hadithLabel => 'الحديث';

  @override
  String get quickAccessTasbih => 'تسبيح';

  @override
  String get weekdayMonday => 'الاثنين';

  @override
  String get weekdayTuesday => 'الثلاثاء';

  @override
  String get weekdayWednesday => 'الأربعاء';

  @override
  String get weekdayThursday => 'الخميس';

  @override
  String get weekdayFriday => 'الجمعة';

  @override
  String get weekdaySaturday => 'السبت';

  @override
  String get weekdaySunday => 'الأحد';

  @override
  String get holidayIslamicNewYear => 'رأس السنة الهجرية';

  @override
  String get holidayDayOfAshura => 'يوم عاشوراء';

  @override
  String get holidayMawlidAlNabi => 'المولد النبوي الشريف';

  @override
  String get holidayStartOfRamadan => 'بداية رمضان';

  @override
  String get holidayLaylatAlQadr => 'ليلة القدر (تقريبًا)';

  @override
  String get holidayEidAlFitr => 'عيد الفطر';

  @override
  String get holidayDayOfArafah => 'يوم عرفة';

  @override
  String get holidayEidAlAdha => 'عيد الأضحى';

  @override
  String get navHomeLabel => 'الرئيسية';

  @override
  String get navQuranLabel => 'القرآن';

  @override
  String get navQiblaLabel => 'القبلة';

  @override
  String get navPrayerLabel => 'الصلاة';

  @override
  String get navMoreLabel => 'المزيد';

  @override
  String get searchSurahHint => 'ابحث بالاسم أو الرقم…';

  @override
  String get searchJuzHint => 'ابحث بالرقم أو باسم السورة…';

  @override
  String get searchPageHint => 'انتقل إلى رقم الصفحة…';

  @override
  String get searchHizbHint => 'انتقل إلى رقم الحزب…';

  @override
  String get hajjUmrahGuideTitle => 'دليل الحج والعمرة';

  @override
  String get hajjUmrahDisclaimer =>
      'خطوات المناسك ونصوص الأدعية مصدرها مجتمعي (برخصة MIT)، وليست إرشادات رسمية من وزارة الحج والعمرة. يُرجى التحقق من عالم مجموعتك قبل الاعتماد عليها في حجك أو عمرتك.';

  @override
  String get umrahTrackLabel => 'العمرة';

  @override
  String get hajjTrackLabel => 'الحج';

  @override
  String get ritualStepsHeading => 'الخطوات';

  @override
  String get relevantDuasHeading => 'أدعية لهذه الخطوة';

  @override
  String get edgeCasesHeading => 'استثناءات وحالات خاصة';

  @override
  String stepsCompletedLabel(int done, int total) {
    return '$done / $total خطوة';
  }

  @override
  String get tawafSaiCounterTitle => 'عداد الطواف والسعي';

  @override
  String get tawafModeLabel => 'الطواف';

  @override
  String get saiModeLabel => 'السعي';

  @override
  String circuitCountLabel(int count, int target) {
    return '$count / $target';
  }

  @override
  String get tawafCompleteMessage =>
      'اكتمل الطواف — صلِّ ركعتين خلف مقام إبراهيم';

  @override
  String get saiCompleteMessage => 'اكتمل السعي';

  @override
  String get pilgrimModeTooltip =>
      'وضع الحاج — تنبيهات عند الاقتراب من موقع مقدس';

  @override
  String get pilgrimModeLocationDenied =>
      'يلزم إذن الموقع لتفعيل تنبيهات وضع الحاج';

  @override
  String pilgrimModeNear(String siteName) {
    return 'أنت بالقرب من $siteName';
  }

  @override
  String get nowPlayingTitle => 'يتم التشغيل الآن';

  @override
  String get nowPlayingNextSurahTooltip => 'السورة التالية';

  @override
  String get nowPlayingPreviousSurahTooltip => 'السورة السابقة';

  @override
  String get nowPlayingStopTooltip => 'إيقاف';

  @override
  String get overlayPermissionTitle => 'إظهار مشغل عائم؟';

  @override
  String get overlayPermissionBody =>
      'يمكن لتطبيق إسلامي إظهار فقاعة صغيرة عائمة فوق التطبيقات الأخرى للتحكم في التشغيل دون الرجوع إلى التطبيق. هل تريد التفعيل؟';

  @override
  String get overlayPermissionAllow => 'تفعيل';

  @override
  String get overlayPermissionNotNow => 'ليس الآن';

  @override
  String get mosqueLocatorTitle => 'أقرب المساجد';

  @override
  String get mosqueLocatorDirections => 'الاتجاهات';

  @override
  String mosqueLocatorDistance(String distance) {
    return 'على بعد $distance';
  }

  @override
  String get mosqueLocatorEmpty => 'لا توجد مساجد قريبة. حاول مرة أخرى لاحقًا.';

  @override
  String mosqueLocatorFailedWithError(String error) {
    return 'تعذّر تحميل المساجد القريبة\n$error';
  }

  @override
  String get mosqueLocatorUnnamedMosque => 'مسجد';

  @override
  String get mosqueLocatorApproximateLocation =>
      'تُعرض النتائج بناءً على موقعك التقريبي. فعّل تحديد الموقع الدقيق لنتائج أفضل.';

  @override
  String get mosqueLocatorCouldNotOpenMaps => 'تعذّر فتح تطبيق الخرائط';

  @override
  String get mosqueLocatorStaleCache =>
      'تعذّر التحديث — تُعرض آخر نتائج محفوظة. اسحب للأسفل للمحاولة مرة أخرى.';

  @override
  String get mosqueLocatorLocationDenied =>
      'يلزم إذن الموقع للعثور على المساجد القريبة منك.';

  @override
  String get mosqueLocatorLocationDeniedForever =>
      'تم إيقاف الموقع لتطبيق إسلامي. فعّله من الإعدادات للعثور على أقرب المساجد.';

  @override
  String get mosqueLocatorLocationServicesOff =>
      'فعّل خدمات الموقع للعثور على المساجد القريبة منك.';

  @override
  String get mosqueLocatorOpenSettings => 'فتح الإعدادات';

  @override
  String get mosqueLocatorUsingLastKnownLocation =>
      'يُستخدم آخر موقع معروف. قد تكون المسافات تقريبية.';

  @override
  String get notificationChannelDailyWerd => 'الورد اليومي';

  @override
  String get notificationChannelDailyWerdDescription => 'تذكير يومي لوردك';

  @override
  String get notificationChannelAdhan => 'الأذان';

  @override
  String get notificationChannelAdhanDescription =>
      'تنبيه عند دخول وقت كل صلاة';

  @override
  String get notificationChannelQuranPlayback => 'تلاوة القرآن';

  @override
  String adhanNotificationTitle(String name) {
    return 'أذان — $name';
  }

  @override
  String adhanNotificationBody(String name) {
    return 'حان وقت صلاة $name';
  }

  @override
  String get notificationFallbackTitle => 'إشعار';

  @override
  String get errorConnectionTimeout =>
      'انتهت مهلة الاتصال. يُرجى التحقق من اتصال الإنترنت.';

  @override
  String get errorRequestTimeout => 'انتهت مهلة الطلب، حاول لاحقًا';

  @override
  String get errorResponseTimeout => 'انتهت مهلة الاستجابة، حاول لاحقًا';

  @override
  String get errorUnauthorized => 'غير مصرّح';

  @override
  String get errorForbidden => 'محظور';

  @override
  String get errorNotFound => 'المورد المطلوب غير موجود.';

  @override
  String get errorInternalServer => 'خطأ داخلي في الخادم';

  @override
  String get errorRateLimit => 'تم تجاوز حد الطلبات، حاول لاحقًا';

  @override
  String get errorServerError => 'خطأ في الخادم. يُرجى المحاولة لاحقًا.';

  @override
  String get errorRequestCancelled => 'تم إلغاء الطلب.';

  @override
  String get errorUnknown => 'حدث خطأ غير متوقع';

  @override
  String get errorNoInternet =>
      'لا يوجد اتصال بالإنترنت. يُرجى التحقق من الشبكة.';

  @override
  String errorRequestFailedWithStatus(String statusCode) {
    return 'فشل الطلب برمز الحالة: $statusCode';
  }

  @override
  String distanceMeters(int count) {
    return '$count م';
  }

  @override
  String distanceKilometers(String count) {
    return '$count كم';
  }

  @override
  String surahNumberLabel(int number) {
    return 'سورة $number';
  }

  @override
  String pageNumberLabel(int number) {
    return 'صفحة $number';
  }

  @override
  String hizbNumberLabel(int number) {
    return 'حزب $number';
  }

  @override
  String get dhikrSubhanAllah => 'سبحان الله';

  @override
  String get dhikrAlhamdulillah => 'الحمد لله';

  @override
  String get dhikrAllahuAkbar => 'الله أكبر';

  @override
  String get dhikrLaIlahaIllaAllah => 'لا إله إلا الله';

  @override
  String get dhikrAstaghfirullah => 'أستغفر الله';

  @override
  String get dhikrCustom => 'مخصص';

  @override
  String get tajweedHamzatUlWasl => 'همزة الوصل';

  @override
  String get tajweedSilent => 'حرف ساكن';

  @override
  String get tajweedLamShamsiyyah => 'اللام الشمسية';

  @override
  String get tajweedMaddaNormal => 'مد طبيعي: حركتان';

  @override
  String get tajweedMaddaPermissible => 'مد جائز: ٢ أو ٤ أو ٦ حركات';

  @override
  String get tajweedMaddaNecessary => 'مد لازم: ٦ حركات';

  @override
  String get tajweedQalqalah => 'قلقلة';

  @override
  String get tajweedMaddaObligatory => 'مد واجب: ٤–٥ حركات';

  @override
  String get tajweedIkhfaShafawi => 'إخفاء شفوي مع الميم';

  @override
  String get tajweedIkhfa => 'إخفاء';

  @override
  String get tajweedIdghamShafawi => 'إدغام شفوي مع الميم';

  @override
  String get tajweedIqlab => 'إقلاب';

  @override
  String get tajweedIdghamGhunnah => 'إدغام بغنة';

  @override
  String get tajweedIdghamNoGhunnah => 'إدغام بغير غنة';

  @override
  String get tajweedIdghamMutajanisayn => 'إدغام متجانسين';

  @override
  String get tajweedIdghamMutaqaribayn => 'إدغام متقاربين';

  @override
  String get tajweedGhunnah => 'غنة: حركتان';

  @override
  String get hadithBookBukhari => 'صحيح البخاري';

  @override
  String get hadithBookMuslim => 'صحيح مسلم';

  @override
  String get hadithBookAbuDawud => 'سنن أبي داود';

  @override
  String get hadithBookTirmidhi => 'جامع الترمذي';

  @override
  String get hadithBookNasai => 'سنن النسائي';

  @override
  String get hadithBookIbnMajah => 'سنن ابن ماجه';

  @override
  String get hadithBookMalik => 'موطأ مالك';

  @override
  String get hadithBookNawawi => 'الأربعون النووية';

  @override
  String get hadithBookQudsi => 'الأربعون القدسية';

  @override
  String get reciterStyleMujawwadMelodic => 'مجوّد (مرنّم)';

  @override
  String get reciterStyleMurattalSlow => 'مرتّل (هادئ)';

  @override
  String get reciterStyleModern => 'حديث';

  @override
  String get reciterStyleTraditional => 'تقليدي';

  @override
  String get reciterStyleMurattal => 'مرتّل';

  @override
  String get azkarCategoryMorning => 'أذكار الصباح';

  @override
  String get azkarCategoryMorningDescription => 'أدعية وأذكار تُقال في الصباح';

  @override
  String get azkarCategoryEvening => 'أذكار المساء';

  @override
  String get azkarCategoryEveningDescription => 'أدعية وأذكار تُقال في المساء';

  @override
  String get azkarCategoryWudu => 'الوضوء والطهارة';

  @override
  String get azkarCategoryWuduDescription => 'أدعية الوضوء والتطهر';

  @override
  String get azkarCategoryPrayer => 'أثناء الصلاة';

  @override
  String get azkarCategoryPrayerDescription => 'أدعية تُقال أثناء الصلاة';

  @override
  String get azkarCategoryAfterPrayer => 'بعد الصلاة';

  @override
  String get azkarCategoryAfterPrayerDescription => 'الذكر والدعاء بعد السلام';

  @override
  String get azkarCategorySleep => 'النوم';

  @override
  String get azkarCategorySleepDescription => 'عند النوم وعند الاستيقاظ';

  @override
  String get azkarCategoryFood => 'الطعام والشراب';

  @override
  String get azkarCategoryFoodDescription => 'قبل الطعام وبعده';

  @override
  String get azkarCategoryTravel => 'السفر';

  @override
  String get azkarCategoryTravelDescription => 'أدعية السفر والطريق';

  @override
  String get azkarCategoryHome => 'المنزل';

  @override
  String get azkarCategoryHomeDescription => 'دخول المنزل والخروج منه';

  @override
  String get azkarCategoryMasjid => 'المسجد';

  @override
  String get azkarCategoryMasjidDescription => 'دخول المسجد والخروج منه';

  @override
  String get azkarCategoryDistress => 'الهم والكرب';

  @override
  String get azkarCategoryDistressDescription => 'أدعية عند الشدة والضيق';

  @override
  String get azkarCategoryForgiveness => 'الاستغفار';

  @override
  String get azkarCategoryForgivenessDescription => 'طلب المغفرة من الله';

  @override
  String get azkarCategoryIllness => 'المرض والشفاء';

  @override
  String get azkarCategoryIllnessDescription => 'أدعية للمريض والاستشفاء';

  @override
  String get azkarCategoryWeather => 'الطقس';

  @override
  String get azkarCategoryWeatherDescription => 'المطر والرعد والريح';

  @override
  String get azkarCategoryKnowledge => 'العلم';

  @override
  String get azkarCategoryKnowledgeDescription => 'طلب العلم النافع';

  @override
  String get azkarCategoryParents => 'الوالدان';

  @override
  String get azkarCategoryParentsDescription => 'الدعاء للوالدين';

  @override
  String get azkarCategoryGuidance => 'الهداية';

  @override
  String get azkarCategoryGuidanceDescription => 'طلب الهداية والتوفيق';

  @override
  String get azkarCategoryGratitude => 'الشكر';

  @override
  String get azkarCategoryGratitudeDescription => 'حمد الله والثناء عليه';

  @override
  String get azkarCategoryProtection => 'الحماية';

  @override
  String get azkarCategoryProtectionDescription => 'الاستعاذة والتحصين';

  @override
  String get azkarCategoryDhikr => 'الذكر';

  @override
  String get azkarCategoryDhikrDescription => 'الأذكار العامة';

  @override
  String get azkarCategoryMarriage => 'الزواج والأسرة';

  @override
  String get azkarCategoryMarriageDescription => 'أدعية الزواج والحياة الأسرية';

  @override
  String get azkarCategoryHajj => 'الحج والعمرة';

  @override
  String get azkarCategoryHajjDescription => 'أدعية المناسك';

  @override
  String get azkarCategoryGrief => 'المصيبة والفقد';

  @override
  String get azkarCategoryGriefDescription => 'أدعية عند الموت والمصيبة';

  @override
  String get azkarCategoryChildren => 'الأبناء';

  @override
  String get azkarCategoryChildrenDescription => 'أدعية للأطفال والمواليد';

  @override
  String get azkarCategoryBusiness => 'الرزق والتجارة';

  @override
  String get azkarCategoryBusinessDescription => 'أدعية الكسب والبركة في المال';

  @override
  String get azkarCategoryNightPrayer => 'قيام الليل';

  @override
  String get azkarCategoryNightPrayerDescription =>
      'أدعية التهجد والوتر والليل';

  @override
  String get azkarCategoryQuranRecitation => 'تلاوة القرآن';

  @override
  String get azkarCategoryQuranRecitationDescription =>
      'أدعية قبل التلاوة وأثناءها';

  @override
  String get namesOfAllahTitle => 'أسماء الله الحسنى';

  @override
  String get namesOfAllahHadith =>
      'قال ﷺ: «إن لله تسعة وتسعين اسمًا، مائة إلا واحدًا، من أحصاها دخل الجنة» متفق عليه';

  @override
  String get namesOfAllahSourceNote =>
      'الأسماء مرتبة كما في رواية الترمذي (3507). وقد ضعّف أهل العلم سرد الأسماء في هذه الرواية، أما الحديث أعلاه فصحيح.';

  @override
  String get namesOfAllahSearchHint => 'ابحث عن اسم أو معنى';

  @override
  String get namesOfAllahNoResults => 'لا توجد أسماء مطابقة';

  @override
  String get zakatTitle => 'حاسبة الزكاة';

  @override
  String get zakatIntro =>
      'اكتب ما حال عليه الحول (سنة هجرية كاملة) من مالك، وبعملة واحدة في كل الخانات.';

  @override
  String get zakatSectionPrices => 'أسعار الجرام اليوم';

  @override
  String get zakatGoldPrice21 => 'الذهب عيار 21';

  @override
  String get zakatSilverPrice => 'الفضة';

  @override
  String get zakatSectionMoney => 'النقود والتجارة';

  @override
  String get zakatCash => 'النقود والمدخرات في البنك';

  @override
  String get zakatTradeGoods => 'بضاعة للبيع بسعر اليوم';

  @override
  String get zakatReceivables => 'ديون لك ترجو سدادها';

  @override
  String get zakatSectionMetals => 'الذهب والفضة بالجرام';

  @override
  String get zakatGold24 => 'ذهب عيار 24';

  @override
  String get zakatGold21 => 'ذهب عيار 21';

  @override
  String get zakatGold18 => 'ذهب عيار 18';

  @override
  String get zakatSilverGrams => 'فضة';

  @override
  String get zakatJewelleryNote =>
      'ذهب المرأة المتخذ للزينة لا زكاة فيه عند جمهور العلماء ودار الإفتاء المصرية، وتجب فيه عند الحنفية. فلا تكتبه إن أخذت بقول الجمهور.';

  @override
  String get zakatSectionDebts => 'ديون عليك';

  @override
  String get zakatDebts => 'ديون مستحقة السداد الآن';

  @override
  String get zakatSectionNisab => 'النصاب';

  @override
  String get zakatNisabGold21 => '85 جرام ذهب عيار 21 (دار الإفتاء المصرية)';

  @override
  String get zakatNisabGold24 => '85 جرام ذهب خالص عيار 24';

  @override
  String get zakatNisabSilver => '595 جرام فضة';

  @override
  String get zakatDueLabel => 'الزكاة الواجبة';

  @override
  String get zakatNetWealth => 'المال بعد خصم الديون';

  @override
  String get zakatNisabValue => 'قيمة النصاب اليوم';

  @override
  String get zakatBelowNisab => 'أقل من النصاب، فلا زكاة فيه.';

  @override
  String get zakatRateNote => '2.5% من المال بعد خصم الديون';

  @override
  String get zakatNeedGoldPrice => 'اكتب سعر جرام الذهب لتظهر النتيجة.';

  @override
  String get zakatNeedSilverPrice => 'اكتب سعر جرام الفضة لتظهر النتيجة.';

  @override
  String get zakatDisclaimer =>
      'هذه نتيجة تقديرية. اسأل أهل العلم في زكاة الزروع والأنعام والأسهم والحالات الخاصة.';

  @override
  String get zakatClear => 'مسح الكل';

  @override
  String get backupTitle => 'النسخة الاحتياطية';

  @override
  String get backupSettingsDescription => 'احفظ بياناتك في ملف أو استرجعها';

  @override
  String get privacyPolicyTitle => 'سياسة الخصوصية';

  @override
  String get privacyPolicyDescription =>
      'ما يستخدمه التطبيق وما يبقى على هاتفك';

  @override
  String get backupSaveTitle => 'حفظ نسخة';

  @override
  String get backupSaveBody =>
      'المفضلة والآيات المحفوظة والختمة والحفظ ومتابعة الصلوات والمداومة والتسبيح وموضع القراءة والإعدادات في ملف واحد. احتفظ به خارج الموبايل، مثل Google Drive.';

  @override
  String get backupSaveAction => 'حفظ ملف النسخة';

  @override
  String get backupRestoreTitle => 'استرجاع نسخة';

  @override
  String get backupRestoreBody =>
      'اختر ملف نسخة حفظته من قبل. التلاوات المحمّلة ليست في الملف، وتحتاج إلى تحميلها من جديد.';

  @override
  String get backupRestoreAction => 'اختيار ملف';

  @override
  String get backupConfirmTitle => 'استبدال بياناتك الحالية؟';

  @override
  String backupConfirmBody(String date) {
    return 'بياناتك الموجودة في التطبيق الآن ستُستبدل بنسخة $date. لا يمكن التراجع عن ذلك.';
  }

  @override
  String get backupConfirmAction => 'استبدال';

  @override
  String get backupRestored => 'رجعت بياناتك';

  @override
  String get backupInvalidFile =>
      'هذا ليس ملف نسخة من التطبيق، أو أنه تالف. لم يتغير شيء.';

  @override
  String get backupTooNew =>
      'هذه النسخة من إصدار أحدث من التطبيق. حدّث التطبيق ثم حاول مرة أخرى.';

  @override
  String get backupFailed => 'حدث خطأ. لم تتغير بياناتك.';

  @override
  String get reciterStyleMuallim => 'المصحف المعلّم';

  @override
  String surahNotRecordedByReciter(String surah) {
    return '$surah غير متاحة بصوت هذا القارئ. اختر سورة أخرى أو قارئًا آخر.';
  }

  @override
  String reciterPartialSurahs(int count) {
    return 'تلاوات من $count سورة';
  }

  @override
  String get offlineDownloadsTitle => 'التلاوات المحمّلة';

  @override
  String get downloadSurahTooltip => 'تحميل للاستماع بدون إنترنت';

  @override
  String get downloadedSurahTooltip => 'محمّلة، تعمل بدون إنترنت';

  @override
  String get downloadingSurahTooltip => 'جارٍ التحميل، اضغط للإلغاء';

  @override
  String surahDownloadCompleted(String surah) {
    return 'سورة $surah جاهزة للاستماع بدون إنترنت';
  }

  @override
  String surahDownloadFailed(String surah) {
    return 'تعذّر تحميل سورة $surah. تحقق من الاتصال وحاول مرة أخرى.';
  }

  @override
  String get removeDownloadTitle => 'حذف التحميل؟';

  @override
  String removeDownloadMessage(String surah) {
    return 'سيتم تشغيل سورة $surah من الإنترنت مرة أخرى.';
  }

  @override
  String get removeAction => 'حذف';

  @override
  String get offlineDownloadsEmpty =>
      'لا توجد تلاوات محمّلة بعد. حمّل السور لتستمع إليها بدون إنترنت.';

  @override
  String offlineDownloadsSummary(int count, String size) {
    return '$count سورة · $size';
  }

  @override
  String get downloadAllSurahsAction => 'تحميل كل السور';

  @override
  String get downloadAllSurahsTitle => 'تحميل المصحف كاملًا؟';

  @override
  String downloadAllSurahsMessage(String reciter) {
    return 'سيتم حفظ ١١٤ سورة بصوت $reciter على هذا الجهاز. قد يستهلك ذلك أكثر من ١ جيجابايت من المساحة والبيانات، ويُفضّل استخدام الواي فاي.';
  }

  @override
  String get downloadAction => 'تحميل';

  @override
  String get cancelDownloadsAction => 'إلغاء التحميل';

  @override
  String downloadsPendingLabel(int count) {
    return 'متبقٍ $count للتحميل';
  }

  @override
  String get deleteAllDownloadsTitle => 'حذف كل التحميلات؟';

  @override
  String deleteAllDownloadsMessage(String reciter) {
    return 'سيتم حذف كل السور المحمّلة بصوت $reciter من هذا الجهاز.';
  }

  @override
  String get deleteAllAction => 'حذف الكل';

  @override
  String downloadSurahsForReciterHint(String reciter) {
    return 'اختر السور لحفظها بصوت $reciter';
  }

  @override
  String get prayerTrackerTitle => 'متابعة الصلوات';

  @override
  String get prayerTrackerToday => 'صلوات اليوم';

  @override
  String get prayerTrackerYesterday => 'صلوات أمس';

  @override
  String get prayerTrackerPickDay => 'اختيار يوم';

  @override
  String prayerTrackerStreak(int days) {
    return 'أيام متتالية كاملة: $days';
  }

  @override
  String get prayerStatusUnmarked => 'تسجيل';

  @override
  String get prayerStatusPrayed => 'صلّيتها';

  @override
  String get prayerStatusJamaah => 'في جماعة';

  @override
  String get prayerStatusMissed => 'فاتتني';

  @override
  String get prayerStatusMadeUp => 'قضيتها';

  @override
  String get prayerStatusExcused => 'عذر شرعي';

  @override
  String get prayerStatusClear => 'مسح التسجيل';

  @override
  String get qadaTitle => 'صلوات عليك قضاؤها';

  @override
  String get qadaDescription =>
      'كل صلاة تسجّلها «فاتتني» تُضاف هنا، ويمكنك إضافة صلوات أقدم.';

  @override
  String get qadaNone => 'ليس عليك صلوات مسجّلة للقضاء';

  @override
  String get qadaMadeUpOne => 'قضيت واحدة';

  @override
  String get qadaAddDays => 'إضافة أيام فائتة';

  @override
  String get qadaAddDaysHint => 'عدد الأيام. تُضاف الصلوات الخمس عن كل يوم.';

  @override
  String get qadaAddOne => 'إضافة صلاة فائتة';

  @override
  String get ramadanTitle => 'رمضان والإمساكية';

  @override
  String ramadanYearTitle(int year) {
    return 'رمضان $year';
  }

  @override
  String ramadanDaysLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'باقي $count يوم',
      many: 'باقي $count يومًا',
      few: 'باقي $count أيام',
      two: 'باقي يومان',
      one: 'يبدأ غدًا',
    );
    return '$_temp0';
  }

  @override
  String ramadanDayNumber(int day) {
    return 'اليوم $day من رمضان';
  }

  @override
  String get ramadanUntilImsak => 'باقي على الإمساك';

  @override
  String get ramadanUntilIftar => 'باقي على الإفطار';

  @override
  String ramadanMomentAt(String name, String time) {
    return '$name الساعة $time';
  }

  @override
  String get ramadanIftar => 'الإفطار';

  @override
  String get ramadanImsak => 'الإمساك';

  @override
  String get ramadanFinished => 'تقبّل الله منا ومنكم، وعيد مبارك';

  @override
  String get ramadanDayColumn => 'اليوم';

  @override
  String get ramadanImsakSetting => 'الإمساك قبل الفجر';

  @override
  String get ramadanImsakNote =>
      'الإمساك وقت احتياطي، والصيام يبدأ من أذان الفجر.';

  @override
  String get ramadanImsakAtFajr => 'مع الفجر';

  @override
  String get ramadanStartSetting => 'أول يوم رمضان في بلدك';

  @override
  String get ramadanStartNote =>
      'التاريخ المتوقع من تقويم أم القرى. لو اختلفت رؤية الهلال في بلدك اختر اليوم الصحيح، وسيتغيّر التاريخ الهجري في التطبيق كله.';

  @override
  String get prayerNotificationsTitle => 'إشعارات الصلاة';

  @override
  String get prayerNotificationsDescription =>
      'الأذان والتذكير قبل الصلاة واختيار التنبيه لكل صلاة.';

  @override
  String get prayerReminderTitle => 'ذكّرني قبل الصلاة';

  @override
  String get prayerReminderDescription => 'إشعار قبل دخول وقت كل صلاة.';

  @override
  String get prayerReminderOff => 'إيقاف';

  @override
  String prayerReminderMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count دقيقة',
      many: '$count دقيقة',
      few: '$count دقائق',
      two: 'دقيقتان',
      one: 'دقيقة',
    );
    return '$_temp0';
  }

  @override
  String get prayerAlertPerPrayerTitle => 'تنبيه كل صلاة';

  @override
  String get prayerAlertModeAdhan => 'أذان';

  @override
  String get prayerAlertModeNotification => 'إشعار فقط';

  @override
  String get prayerAlertModeOff => 'بدون تنبيه';

  @override
  String get adhanSoundTitle => 'صوت الأذان';

  @override
  String get adhanSoundDescription =>
      'يُستخدم لكل الصلوات، ويمكنك اختيار أذان مختلف لأي صلاة من الأسفل. يُنزَّل صوت المؤذن مرة واحدة ثم يعمل بدون إنترنت.';

  @override
  String get adhanDownloadFailed =>
      'تعذّر تنزيل الأذان. تحقق من الاتصال وحاول مرة أخرى.';

  @override
  String get adhanLengthFull => 'أذان كامل';

  @override
  String get adhanLengthTakbeer => 'تكبير فقط';

  @override
  String get adhanSoundSameAsOthers => 'مثل باقي الصلوات';

  @override
  String adhanSoundForPrayer(String prayer) {
    return 'أذان $prayer';
  }

  @override
  String get adhanDownloadPromptTitle => 'أصوات المؤذنين';

  @override
  String adhanDownloadPromptBody(int size) {
    return 'هل تريد تنزيل أصوات المؤذنين لتختار منها وتعمل بدون إنترنت؟ الحجم حوالي $size ميجابايت.';
  }

  @override
  String get adhanDownloadPromptAccept => 'تنزيل';

  @override
  String get notificationChannelPrayer => 'مواقيت الصلاة';

  @override
  String get notificationChannelPrayerDescription =>
      'إشعار دخول وقت الصلاة بدون صوت الأذان';

  @override
  String get notificationChannelReminder => 'التذكير قبل الصلاة';

  @override
  String get notificationChannelReminderDescription =>
      'تذكير قبل دخول وقت كل صلاة';

  @override
  String get notificationChannelMessages => 'الرسائل';

  @override
  String get notificationChannelMessagesDescription =>
      'الرسائل التي يرسلها التطبيق';

  @override
  String prayerReminderNotificationTitle(String name) {
    return 'اقترب وقت صلاة $name';
  }

  @override
  String prayerReminderNotificationBody(String time) {
    return 'الأذان الساعة $time';
  }

  @override
  String get exactAlarmsDisabledMessage =>
      'التنبيهات قد تتأخر والتذكير متوقف، لأن التطبيق غير مسموح له بضبط منبّهات دقيقة.';

  @override
  String get allowButton => 'السماح';

  @override
  String get changeReciterLabel => 'تغيير القارئ';

  @override
  String get recentRecitersLabel => 'المستخدمون مؤخرًا';

  @override
  String get allRecitersLabel => 'كل القراء';

  @override
  String get rewindTenSecondsTooltip => 'رجوع ١٠ ثوانٍ';

  @override
  String get forwardTenSecondsTooltip => 'تقديم ١٠ ثوانٍ';

  @override
  String get continueListeningTitle => 'كمّل الاستماع';

  @override
  String continueListeningAyah(int ayah) {
    return 'الآية $ayah';
  }

  @override
  String get sleepTimerTitle => 'مؤقت النوم';

  @override
  String sleepTimerMinutes(int minutes) {
    return 'بعد $minutes دقيقة';
  }

  @override
  String sleepTimerMinutesShort(int minutes) {
    return '$minutes د';
  }

  @override
  String get sleepTimerEndOfSurah => 'مع نهاية السورة';

  @override
  String get sleepTimerEndOfRange => 'مع نهاية الآيات المحددة';

  @override
  String get sleepTimerEndShort => 'مع النهاية';

  @override
  String get sleepTimerOff => 'إلغاء المؤقت';

  @override
  String get playbackSpeedTitle => 'سرعة التلاوة';

  @override
  String get playbackSpeedNormal => 'عادية';

  @override
  String get addFavoriteReciterTooltip => 'إضافة إلى القراء المفضلين';

  @override
  String get removeFavoriteReciterTooltip => 'إزالة من القراء المفضلين';

  @override
  String get repeatLabel => 'تكرار';

  @override
  String get repeatSurahTitle => 'تكرار السورة';

  @override
  String get repeatRangeTitle => 'تكرار الآيات المحددة';

  @override
  String get repeatOff => 'بدون تكرار';

  @override
  String repeatTimes(int times) {
    String _temp0 = intl.Intl.pluralLogic(
      times,
      locale: localeName,
      other: '$times مرة',
      few: '$times مرات',
      two: 'مرتين',
      one: 'مرة واحدة',
    );
    return '$_temp0';
  }

  @override
  String repeatTimesShort(int times) {
    String _temp0 = intl.Intl.pluralLogic(
      times,
      locale: localeName,
      other: '$times مرة',
      few: '$times مرات',
      two: 'مرتين',
      one: 'مرة',
    );
    return '$_temp0';
  }

  @override
  String get repeatForever => 'تكرار على طول';

  @override
  String get repeatForeverShort => 'على طول';

  @override
  String get sheikhsTitle => 'الشيوخ';

  @override
  String sheikhRecordingsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count تلاوة',
      few: '$count تلاوات',
      two: 'تلاوتان',
      one: 'تلاوة واحدة',
    );
    return '$_temp0';
  }

  @override
  String get sheikhRecordingsTitle => 'التلاوات';

  @override
  String get sheikhSurahsTitle => 'السور';

  @override
  String playSurahTooltip(String surah) {
    return 'تشغيل $surah';
  }

  @override
  String pauseSurahTooltip(String surah) {
    return 'إيقاف $surah مؤقتًا';
  }

  @override
  String sheikhSurahsAvailable(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count سورة',
      few: '$count سور',
      two: 'سورتان',
      one: 'سورة واحدة',
    );
    return '$_temp0';
  }

  @override
  String get quranRadioTitle => 'إذاعة القرآن الكريم';

  @override
  String get quranRadioDescription =>
      'البث المباشر من القاهرة على موقع ماسبيرو';

  @override
  String get quranRadioCouldNotOpen => 'تعذّر فتح صفحة البث';

  @override
  String get stopAtSurahEnd => 'الوقوف عند نهاية السورة';

  @override
  String get stopAtSurahEndHint => 'من غير ما يكمل على السورة اللي بعدها';

  @override
  String get stopAtSurahEndShort => 'يقف بعدها';
}
