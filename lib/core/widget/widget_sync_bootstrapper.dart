import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:home_widget/home_widget.dart';

import '../../features/duas/presentation/controllers/azkar_providers.dart';
import '../../features/duas/presentation/pages/azkar_categories_page.dart';
import '../../features/hijri_calendar/presentation/pages/hijri_calendar_page.dart';
import '../../features/hijri_calendar/service/hijri_calendar_service.dart';
import '../../features/home/presentation/controllers/shell_providers.dart';
import '../../features/prayer_times/presentation/controllers/prayer_times_providers.dart';
import '../../features/quran/presentation/controllers/quran_providers.dart';
import '../../features/quran/presentation/pages/quran_chapter_detail_page.dart';
import '../../features/settings/presentation/controllers/widget_preferences_providers.dart';
import '../localization/app_localizations.dart';
import '../localization/context_l10n_extension.dart';
import '../navigation/root_navigator.dart';
import 'widget_content_builder.dart';
import 'widget_content_kind.dart';
import 'widget_data_service.dart';
import 'widget_timeline.dart';

/// Invisible widget that keeps the OS home-screen widget's data fresh
/// whenever what it shows changes in the app, and opens the matching page when
/// the widget is tapped. Mount once near the app root (MainShell) so it stays
/// active app-wide.
class WidgetSyncBootstrapper extends ConsumerStatefulWidget {
  const WidgetSyncBootstrapper({super.key});

  @override
  ConsumerState<WidgetSyncBootstrapper> createState() =>
      _WidgetSyncBootstrapperState();
}

class _WidgetSyncBootstrapperState
    extends ConsumerState<WidgetSyncBootstrapper> {
  Timer? _debounce;
  Timer? _iosTimer;
  StreamSubscription<Uri?>? _taps;
  AppLocalizations? _l10n;
  int _serial = 0;

  @override
  void initState() {
    super.initState();
    // The iOS widget only has the next prayer it was last given, so it has to
    // be told when that changes. Android works it out from the timeline.
    if (Platform.isIOS) {
      _iosTimer = Timer.periodic(const Duration(minutes: 1), (_) => _sync());
    }
    if (Platform.isAndroid) {
      _taps = HomeWidget.widgetClicked.listen(_open);
      unawaited(HomeWidget.initiallyLaunchedFromHomeWidget().then(_open));
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Also runs first thing, and again when the app's language changes.
    final l10n = context.l10n;
    if (l10n.localeName == _l10n?.localeName) return;
    _l10n = l10n;
    _sync();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _iosTimer?.cancel();
    unawaited(_taps?.cancel());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(prayerTimesProvider.select((s) => s.config), (_, _) => _sync());
    ref.listen(ayahOfTheDayProvider, (_, _) => _sync());
    ref.listen(duaOfTheDayProvider, (_, _) => _sync());
    ref.listen(widgetPreferencesProvider, (_, next) {
      final kinds = next.valueOrNull;
      if (kinds != null) {
        unawaited(_pushChoice(() => WidgetDataService.pushEnabledKinds(kinds)));
      }
    });
    if (defaultTargetPlatform == TargetPlatform.android) {
      ref.listen(widgetTurnSecondsProvider, (_, next) {
        final seconds = next.valueOrNull;
        if (seconds != null) {
          unawaited(
            _pushChoice(() => WidgetDataService.pushTurnSeconds(seconds)),
          );
        }
      });
    }
    return const SizedBox.shrink();
  }

  /// Straight away, unlike [_sync]: the user is likely to go and look at the
  /// widget right after choosing what it shows.
  Future<void> _pushChoice(Future<void> Function() push) async {
    try {
      await push();
    } catch (e, st) {
      debugPrint('Widget sync failed: $e\n$st');
    }
  }

  /// Several of the sources settle together while the app starts, so wait for
  /// a quiet moment.
  void _sync() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 500), () async {
      try {
        await _push();
      } catch (e, st) {
        debugPrint('Widget sync failed: $e\n$st');
      }
    });
  }

  Future<void> _push() async {
    final serial = ++_serial;
    final l10n = _l10n!;
    final kinds = ref.read(widgetPreferencesProvider).valueOrNull;
    if (kinds != null) await WidgetDataService.pushEnabledKinds(kinds);
    if (!mounted) return;

    final config = ref.read(prayerTimesProvider).config;
    final ayah = ref.read(ayahOfTheDayProvider).valueOrNull;
    if (!Platform.isIOS) {
      if (config == null) return;
      final timeline = await WidgetTimeline.load(
        config: config,
        l10n: l10n,
        today: ayah,
      );
      if (serial != _serial) return;
      await WidgetDataService.pushTimeline(timeline);
      await WidgetDataService.pushCity(
        config.latitude,
        config.longitude,
        l10n.localeName,
      );
      return;
    }

    final now = DateTime.now();
    final dua = ref.read(duaOfTheDayProvider).valueOrNull;
    final hijri = ref.read(hijriCalendarServiceProvider);
    for (final content in [
      if (config != null) WidgetContentBuilder.prayer(config, now, l10n),
      if (ayah != null) WidgetContentBuilder.ayah(ayah, l10n),
      if (dua != null) WidgetContentBuilder.dua(dua, l10n),
      WidgetContentBuilder.hijri(hijri, now, l10n),
    ]) {
      await WidgetDataService.pushIosContent(content);
    }
    if (config != null) {
      await WidgetDataService.pushIosPrayerSchedule(
        WidgetContentBuilder.prayerSchedule(config, now, l10n),
        date: WidgetContentBuilder.compactDate(now, l10n),
      );
    }
  }

  /// Opens the page for the content that was tapped: `eslamy://widget/ayah`.
  void _open(Uri? uri) {
    if (!mounted || uri == null || uri.pathSegments.isEmpty) return;
    final kind = WidgetContentKindX.fromStorageKey(uri.pathSegments.last);
    final navigator = rootNavigatorKey.currentState;
    if (kind == null || navigator == null) return;
    navigator.popUntil((route) => route.isFirst);
    final tab = ref.read(mainTabIndexProvider.notifier);
    switch (kind) {
      case WidgetContentKind.prayer:
        tab.state = 2;
      case WidgetContentKind.ayah:
        unawaited(_openAyahOfTheDay(navigator));
      case WidgetContentKind.dua:
        navigator.push(
          MaterialPageRoute(builder: (_) => const AzkarCategoriesPage()),
        );
      case WidgetContentKind.hijri:
        navigator.push(
          MaterialPageRoute(builder: (_) => const HijriCalendarPage()),
        );
    }
  }

  Future<void> _openAyahOfTheDay(NavigatorState navigator) async {
    final arabic = _l10n!.localeName == 'ar';
    try {
      final ayah = await ref.read(ayahOfTheDayProvider.future);
      if (!mounted) return;
      await navigator.push(
        MaterialPageRoute(
          builder:
              (_) => QuranChapterDetailPage(
                chapterNumber: ayah.chapterNumber,
                chapterName:
                    arabic ? ayah.chapterArabicName : ayah.chapterEnglishName,
                startingAyah: ayah.verseNumber,
              ),
        ),
      );
    } catch (e) {
      // The app is open on its home page, which shows the error itself.
      debugPrint('Opening the ayah of the day failed: $e');
    }
  }
}
