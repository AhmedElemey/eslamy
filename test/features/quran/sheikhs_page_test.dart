import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:eslamy/core/localization/app_localizations.dart';
import 'package:eslamy/features/quran/models/quran_models.dart';
import 'package:eslamy/features/quran/models/sheikh.dart';
import 'package:eslamy/features/quran/presentation/controllers/quran_providers.dart';
import 'package:eslamy/features/quran/presentation/pages/sheikh_page.dart';
import 'package:eslamy/features/quran/presentation/pages/sheikhs_page.dart';
import 'package:eslamy/features/quran/service/quran_audio_handler.dart';
import 'package:eslamy/features/quran/service/quran_audio_service.dart';
import 'package:eslamy/features/quran/service/quran_download_service.dart';

/// Records what the page asks to play instead of loading audio.
class _FakeHandler extends QuranAudioHandler {
  final played = <(int, String?)>[];

  @override
  Future<void> playSurah(
    int chapterNumber, {
    Reciter? reciter,
    double startFraction = 0,
    int? repeats = 0,
  }) async => played.add((chapterNumber, reciter?.relativePath));
}

void main() {
  late Directory root;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    root = Directory.systemTemp.createTempSync('sheikhs_page');
    QuranDownloadService.rootDirectoryProvider = () async => root;
  });

  tearDown(() => root.deleteSync(recursive: true));

  Future<(ProviderContainer, _FakeHandler)> pump(
    WidgetTester tester, {
    Size size = const Size(400, 900),
    double textScale = 1,
    String language = 'ar',
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final handler = _FakeHandler();
    final container = ProviderContainer(
      overrides: [quranAudioHandlerProvider.overrideWithValue(handler)],
    );
    addTearDown(container.dispose);
    // The app keeps this alive from launch; here it must finish restoring.
    container.read(selectedReciterProvider);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          locale: Locale(language),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder:
              (context, child) => MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(textScaler: TextScaler.linear(textScale)),
                child: child!,
              ),
          home: const SheikhsPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return (container, handler);
  }

  Future<void> search(WidgetTester tester, String text) async {
    await tester.enterText(find.byType(TextField), text);
    await tester.pumpAndSettle();
  }

  group('groupSheikhs', () {
    final sheikhs = groupSheikhs();

    test('lists each sheikh once and keeps every recording', () {
      final names = sheikhs.map((s) => s.arabicName);
      expect(names.toSet(), hasLength(names.length));
      expect(
        sheikhs.expand((s) => s.recordings).map((r) => r.key).toSet(),
        QuranAudioService.getAvailableReciters().toSet(),
      );
    });

    test('drops the style from a shared English name', () {
      final names = sheikhs.map((s) => s.name);
      expect(names, contains('Abdul Basit'));
      expect(names, contains('Mohammed Siddiq Al Minshawi'));
    });
  });

  testWidgets('search finds a sheikh and opens their recordings', (
    tester,
  ) async {
    final (container, handler) = await pump(tester);
    await search(tester, 'المنشاوى');
    expect(find.text('محمد صديق المنشاوي'), findsOneWidget);
    expect(find.text('3 تلاوات'), findsOneWidget);

    await tester.tap(find.text('محمد صديق المنشاوي'));
    await tester.pumpAndSettle();
    expect(find.byType(SheikhPage), findsOneWidget);
    expect(find.byType(ChoiceChip), findsNWidgets(3));

    await tester.tap(find.text('المصحف المعلّم'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.play_circle_fill_rounded).at(1));
    await tester.pumpAndSettle();
    const key = 'Mohammed_Siddiq_Al_Minshawi_Muallim';
    expect(handler.played, [(2, key)]);
    expect(container.read(selectedReciterProvider)?.relativePath, key);
    expect(tester.takeException(), isNull);
  });

  testWidgets('lists only the surahs a sheikh recorded', (tester) async {
    await pump(tester, language: 'en');
    await search(tester, 'Saeed');
    await tester.tap(find.byType(SheikhPhoto));
    await tester.pumpAndSettle();
    expect(find.text('38 surahs'), findsOneWidget);
    expect(find.text('114 surahs'), findsNothing);
  });

  testWidgets('a starred sheikh moves to the front; unstarring undoes it', (
    tester,
  ) async {
    final (container, _) = await pump(tester);
    await search(tester, 'الحصري');
    await tester.tap(find.text('محمود خليل الحصري'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.star_border_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await search(tester, '');

    final first = tester.getTopRight(find.byType(SheikhPhoto).first);
    final starred = tester.getTopRight(
      find
          .descendant(
            of: find.ancestor(
              of: find.text('محمود خليل الحصري'),
              matching: find.byType(Column),
            ),
            matching: find.byType(SheikhPhoto),
          )
          .first,
    );
    expect(starred, first);

    await tester.tap(find.text('محمود خليل الحصري'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.star_rounded));
    await tester.pumpAndSettle();
    expect(container.read(favoriteRecitersProvider), isEmpty);
  });

  for (final language in ['ar', 'en', 'it']) {
    testWidgets('fits a small phone with large text ($language)', (
      tester,
    ) async {
      await pump(
        tester,
        size: const Size(320, 560),
        textScale: 1.6,
        language: language,
      );
      expect(tester.takeException(), isNull);
      await tester.tap(find.byType(SheikhPhoto).first);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }
}
