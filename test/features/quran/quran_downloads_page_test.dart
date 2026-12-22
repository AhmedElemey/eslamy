import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:eslamy/core/localization/app_localizations.dart';
import 'package:eslamy/features/quran/presentation/controllers/quran_downloads_providers.dart';
import 'package:eslamy/features/quran/presentation/pages/quran_downloads_page.dart';
import 'package:eslamy/features/quran/presentation/widgets/surah_download_button.dart';
import 'package:eslamy/features/quran/service/quran_download_service.dart';

void main() {
  late Directory root;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    root = Directory.systemTemp.createTempSync('quran_downloads_page');
    QuranDownloadService.rootDirectoryProvider = () async => root;
  });

  tearDown(() => root.deleteSync(recursive: true));

  testWidgets('shows the selected reciter, its downloads and every surah', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final f = File('${root.path}/Abdul_Basit_Mujawwad/001.mp3');
      await f.parent.create(recursive: true);
      await f.writeAsBytes(List.filled(2048, 1));
    });

    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final container = ProviderContainer();
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const QuranDownloadsPage(),
        ),
      ),
    );
    // The disk scan is real file I/O, so run it outside the fake clock.
    await tester.runAsync(
      () => container.read(quranDownloadsProvider.notifier).refresh(),
    );
    await tester.pump();

    expect(find.text('Offline downloads'), findsOneWidget);
    expect(find.text('1 surahs · 2.0 KB'), findsOneWidget);
    expect(find.text('Download all surahs'), findsOneWidget);
    expect(find.text('Al-Fatiha'), findsOneWidget);
    expect(find.byType(SurahDownloadButton), findsWidgets);
    expect(find.byIcon(Icons.download_done_rounded), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
