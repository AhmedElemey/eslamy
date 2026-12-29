import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:url_launcher_platform_interface/link.dart';
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';

import 'package:eslamy/core/localization/app_localizations.dart';
import 'package:eslamy/features/home/presentation/widgets/quran_radio.dart';
import 'package:eslamy/features/quran/presentation/controllers/quran_providers.dart';
import 'package:eslamy/features/quran/service/quran_audio_handler.dart';

class _FakeLauncher extends UrlLauncherPlatform
    with MockPlatformInterfaceMixin {
  _FakeLauncher(this.result);
  final bool result;
  final opened = <(String, PreferredLaunchMode)>[];

  @override
  LinkDelegate? get linkDelegate => null;

  @override
  Future<bool> launchUrl(String url, LaunchOptions options) async {
    opened.add((url, options.mode));
    return result;
  }
}

void main() {
  Future<_FakeLauncher> tapCard(
    WidgetTester tester, {
    required bool result,
    String language = 'ar',
    Size size = const Size(400, 900),
    double textScale = 1,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final launcher = _FakeLauncher(result);
    UrlLauncherPlatform.instance = launcher;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          quranAudioHandlerProvider.overrideWithValue(QuranAudioHandler()),
        ],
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
          home: const Scaffold(body: QuranRadioCard()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byType(QuranRadioCard));
    await tester.pumpAndSettle();
    return launcher;
  }

  testWidgets('opens the official live page in the browser', (tester) async {
    final launcher = await tapCard(tester, result: true);
    expect(find.text('إذاعة القرآن الكريم'), findsOneWidget);
    expect(launcher.opened, [
      (
        'https://www.maspero.eg/stream/7',
        PreferredLaunchMode.externalApplication,
      ),
    ]);
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('says so when the page cannot be opened', (tester) async {
    await tapCard(tester, result: false);
    expect(find.text('تعذّر فتح صفحة البث'), findsOneWidget);
  });

  testWidgets('fits a small phone with large text', (tester) async {
    await tapCard(
      tester,
      result: true,
      language: 'it',
      size: const Size(320, 600),
      textScale: 1.6,
    );
    expect(tester.takeException(), isNull);
  });
}
