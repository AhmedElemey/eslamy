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
import 'package:eslamy/features/quran/models/quran_models.dart';
import 'package:eslamy/features/quran/presentation/controllers/quran_providers.dart';
import 'package:eslamy/features/quran/presentation/widgets/quran_mini_player_bar.dart';
import 'package:eslamy/features/quran/presentation/widgets/reciter_selection_widget.dart';
import 'package:eslamy/features/quran/service/quran_audio_handler.dart';

Widget _app(QuranAudioHandler handler) => ProviderScope(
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
    home: const Scaffold(),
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
  });
}
