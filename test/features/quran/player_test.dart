import 'dart:io';

import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:eslamy/core/localization/app_localizations.dart';
import 'package:eslamy/core/navigation/now_playing_navigation.dart';
import 'package:eslamy/core/navigation/root_navigator.dart';
import 'package:eslamy/core/utils/arabic_search.dart';
import 'package:eslamy/features/home/presentation/widgets/continue_listening_card.dart';
import 'package:eslamy/features/quran/models/listening_progress.dart';
import 'package:eslamy/features/quran/models/quran_models.dart';
import 'package:eslamy/features/quran/presentation/controllers/quran_providers.dart';
import 'package:eslamy/features/quran/presentation/pages/quran_now_playing_page.dart';
import 'package:eslamy/features/quran/presentation/widgets/quran_mini_player_bar.dart';
import 'package:eslamy/features/quran/presentation/widgets/reciter_selection_widget.dart';
import 'package:eslamy/features/quran/service/player_preferences_service.dart';
import 'package:eslamy/features/quran/service/quran_audio_handler.dart';
import 'package:eslamy/features/quran/service/quran_audio_service.dart';

const _reciter = Reciter(
  id: 3,
  name: 'Mishary Rashid Alafasy',
  arabicName: 'مشاري راشد العفاسي',
  relativePath: 'Mishary_Rashid_Alafasy',
);

Widget _app(QuranAudioHandler handler, {Widget home = const Scaffold()}) =>
    ProviderScope(
      overrides: [
        quranAudioHandlerProvider.overrideWithValue(handler),
        chaptersProvider.overrideWith((ref) async => <QuranChapter>[]),
      ],
      child: MaterialApp(
        navigatorKey: rootNavigatorKey,
        navigatorObservers: [RootRouteTracker.instance],
        locale: const Locale('ar'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder:
            (context, child) => Stack(
              fit: StackFit.expand,
              children: [child!, const QuranMiniPlayerBar()],
            ),
        home: home,
      ),
    );

void main() {
  test('release builds keep the media button icons', () {
    // audio_service looks these up by name, so the resource shrinker can't see
    // they are used. Without them Android 13+ shows no playback notification.
    final keep =
        File('android/app/src/main/res/raw/keep.xml').readAsStringSync();
    expect(keep, contains('@drawable/audio_service_*'));
  });

  group('resumeFractionFor', () {
    test('keeps the same share of the surah', () {
      expect(
        resumeFractionFor(
          position: const Duration(minutes: 30),
          duration: const Duration(hours: 2),
        ),
        0.25,
      );
    });

    test('starts over near the beginning or with no known length', () {
      expect(
        resumeFractionFor(
          position: const Duration(seconds: 3),
          duration: const Duration(minutes: 1),
        ),
        0,
      );
      expect(
        resumeFractionFor(position: const Duration(minutes: 3), duration: null),
        0,
      );
    });

    test('never lands on the very end', () {
      expect(
        resumeFractionFor(
          position: const Duration(minutes: 1),
          duration: const Duration(minutes: 1),
        ),
        lessThan(1),
      );
    });
  });

  test('foldForSearch matches common Arabic spelling variants', () {
    expect(foldForSearch('أحمد'), foldForSearch('احمد'));
    expect(foldForSearch('عبد الله'), foldForSearch('عبدالله'));
    expect(foldForSearch('مصطفى'), foldForSearch('مصطفي'));
    expect(foldForSearch('مُحَمَّد'), foldForSearch('محمد'));
    expect(foldForSearch('Al Sudais'), foldForSearch('alsudais'));
  });

  test('listening progress survives a save and load', () async {
    SharedPreferences.setMockInitialValues({});
    await PlayerPreferencesService.saveProgress(
      const ListeningProgress(
        chapterNumber: 2,
        reciter: _reciter,
        rangeStart: 10,
        rangeEnd: 20,
        rangeAyah: 14,
      ),
    );
    final loaded = await PlayerPreferencesService.loadProgress();
    expect(loaded!.chapterNumber, 2);
    expect(loaded.reciter.relativePath, _reciter.relativePath);
    expect(loaded.isRange, isTrue);
    expect(loaded.rangeAyah, 14);

    await PlayerPreferencesService.saveProgress(null);
    expect(await PlayerPreferencesService.loadProgress(), isNull);
  });

  testWidgets('the sleep timer clears itself when it fires', (tester) async {
    final handler = QuranAudioHandler();
    handler.startSleepTimer(const Duration(minutes: 15));
    expect(handler.sleepTimer.value?.endsAt, isNotNull);
    await tester.pump(const Duration(minutes: 14));
    expect(handler.sleepTimer.value, isNotNull);
    await tester.pump(const Duration(minutes: 2));
    expect(handler.sleepTimer.value, isNull);

    handler.sleepAtEndOfTrack();
    expect(handler.sleepTimer.value?.endsAt, isNull);
    handler.cancelSleepTimer();
    expect(handler.sleepTimer.value, isNull);
  });

  test('stopping at the end waits for a few repeats, but not for endless '
      'ones', () async {
    SharedPreferences.setMockInitialValues({});
    final handler = QuranAudioHandler();
    handler.sleepAtEndOfTrack();
    handler.setStopAtEnd(true);
    handler.setRepeatsLeft(2);
    expect(handler.sleepTimer.value, isNotNull);
    expect(handler.stopAtEnd.value, isTrue);

    handler.setRepeatsLeft(null);
    expect(handler.sleepTimer.value, isNull);
    expect(handler.stopAtEnd.value, isFalse);

    handler.setStopAtEnd(true);
    expect(handler.repeatsLeft.value, 0);

    handler.setRepeatsLeft(null);
    handler.sleepAtEndOfTrack();
    expect(handler.repeatsLeft.value, 0);
  });

  test('stopping at the end stays on after a restart', () async {
    SharedPreferences.setMockInitialValues({});
    QuranAudioHandler().setStopAtEnd(true);
    await pumpEventQueue();
    final restarted = QuranAudioHandler();
    await restarted.restoreStopAtEnd();
    expect(restarted.stopAtEnd.value, isTrue);
  });

  group('player UI', () {
    late QuranAudioHandler handler;

    setUp(() {
      SharedPreferences.setMockInitialValues({});
      RootRouteTracker.instance.resetForTest();
      handler = QuranAudioHandler();
      handler.mediaItem.add(
        const MediaItem(id: 'x', title: 'الكهف', extras: {'chapterNumber': 18}),
      );
    });

    testWidgets('mini player hides under sheets and returns after', (
      tester,
    ) async {
      await tester.pumpWidget(_app(handler));
      await tester.pumpAndSettle();
      expect(find.text('الكهف'), findsOneWidget);

      showModalBottomSheet<void>(
        context: rootNavigatorKey.currentContext!,
        builder: (_) => const SizedBox(height: 100),
      );
      await tester.pumpAndSettle();
      expect(find.text('الكهف'), findsNothing);

      rootNavigatorKey.currentState!.pop();
      await tester.pumpAndSettle();
      expect(find.text('الكهف'), findsOneWidget);
    });

    for (final size in const [Size(320, 568), Size(360, 780)]) {
      testWidgets('repeat is chosen from the player at $size', (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          _app(handler, home: const QuranNowPlayingPage()),
        );
        await tester.pump(const Duration(seconds: 1));
        Future<void> choose(String current, String option) async {
          await tester.tap(find.text(current));
          await tester.pump();
          await tester.pump(const Duration(seconds: 1));
          await tester.tap(find.text(option));
          await tester.pump();
          await tester.pump(const Duration(seconds: 1));
        }

        await choose('تكرار', 'الوقوف عند نهاية السورة');
        expect(handler.stopAtEnd.value, isTrue);
        // The switch leaves the sheet open, so a repeat can be added.
        await tester.tap(find.text('بدون تكرار'));
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        await choose('يقف بعدها', 'الوقوف عند نهاية السورة');
        expect(handler.stopAtEnd.value, isFalse);
        await tester.tap(find.text('مرتين'));
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        expect(handler.repeatsLeft.value, 2);
        await choose('مرتين', 'مرة واحدة');
        expect(handler.repeatsLeft.value, 1);
        await choose('مرة', 'تكرار على طول');
        expect(handler.repeatsLeft.value, isNull);
        await choose('على طول', 'بدون تكرار');
        expect(handler.repeatsLeft.value, 0);
        expect(find.text('تكرار'), findsOneWidget);
      });
    }

    testWidgets('picker finds a reciter typed without hamza and remembers '
        'the previous one', (tester) async {
      await tester.pumpWidget(_app(handler));
      await tester.pumpAndSettle();
      Future<void> openPicker() async {
        showModalBottomSheet<void>(
          context: rootNavigatorKey.currentContext!,
          isScrollControlled: true,
          builder: (_) => const ReciterSelectionDialog(),
        );
        await tester.pumpAndSettle();
      }

      await openPicker();
      await tester.enterText(find.byType(TextField), 'احمد نعينع');
      await tester.pumpAndSettle();
      await tester.tap(find.text('أحمد نعينع'));
      await tester.pumpAndSettle();
      expect(find.byType(ReciterSelectionDialog), findsNothing);

      await openPicker();
      expect(find.text('المستخدمون مؤخرًا'), findsOneWidget);
    });

    test('a surah the reciter never recorded is refused', () async {
      const sayed = Reciter(
        id: 39,
        name: 'El Sayed Saeed',
        arabicName: 'السيد سعيد',
        relativePath: 'El_Sayed_Saeed',
      );
      final before = handler.mediaItem.value;
      await expectLater(
        handler.playSurah(10, reciter: sayed),
        throwsA(isA<SurahNotRecordedException>()),
      );
      await expectLater(
        handler.playAyahRange(10, fromAyah: 1, toAyah: 1, reciter: sayed),
        throwsA(isA<SurahNotRecordedException>()),
      );
      expect(handler.mediaItem.value, before);
    });

    testWidgets('home card offers the saved recitation until audio is loaded', (
      tester,
    ) async {
      await PlayerPreferencesService.saveProgress(
        const ListeningProgress(
          chapterNumber: 18,
          reciter: _reciter,
          fraction: 0.5,
          position: Duration(minutes: 14),
        ),
      );
      handler.mediaItem.add(null);
      await tester.pumpWidget(
        _app(handler, home: const Scaffold(body: ContinueListeningCard())),
      );
      await tester.pumpAndSettle();
      expect(find.text('كمّل الاستماع'), findsOneWidget);
      expect(find.textContaining('14:00'), findsOneWidget);

      handler.mediaItem.add(const MediaItem(id: 'x', title: 'x'));
      await tester.pumpAndSettle();
      expect(find.text('كمّل الاستماع'), findsNothing);
    });

    testWidgets('favorite reciters are listed right after the current one', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({
        'favorite_reciters': ['Ahmed_Naina'],
      });
      // Tall enough for the lazy list to build every reciter.
      tester.view.physicalSize = const Size(800, 6000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      handler.mediaItem.add(null);
      await tester.pumpWidget(
        _app(handler, home: const Scaffold(body: ReciterSelectionDialog())),
      );
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.star_rounded), findsOneWidget);
      final favorite = tester.getTopLeft(find.text('أحمد نعينع')).dy;
      final other = tester.getTopLeft(find.text('مشاري راشد العفاسي')).dy;
      expect(favorite, lessThan(other));
    });

    testWidgets('picking a reciter without the loaded surah says so', (
      tester,
    ) async {
      handler.mediaItem.add(
        const MediaItem(id: 'x', title: 'يونس', extras: {'chapterNumber': 10}),
      );
      await tester.pumpWidget(_app(handler));
      await tester.pumpAndSettle();
      showModalBottomSheet<void>(
        context: rootNavigatorKey.currentContext!,
        isScrollControlled: true,
        builder: (_) => const ReciterSelectionDialog(),
      );
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'السيد سعيد');
      await tester.pumpAndSettle();
      expect(find.textContaining('38'), findsOneWidget);
      await tester.tap(find.text('السيد سعيد').last);
      await tester.pumpAndSettle();
      expect(find.textContaining('غير متاحة بصوت هذا القارئ'), findsOneWidget);
    });
  });
}
