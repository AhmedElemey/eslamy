import 'package:audio_service/audio_service.dart';
import 'package:eslamy/core/localization/app_localizations.dart';
import 'package:eslamy/features/hajj_umrah/presentation/pages/tawaf_sai_counter_page.dart';
import 'package:eslamy/features/quran/presentation/controllers/quran_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets(
    'the counter shows its dua in Arabic and fits a small phone with the player on',
    (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      SharedPreferences.setMockInitialValues({});
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            currentMediaItemProvider.overrideWith(
              (ref) => Stream.value(const MediaItem(id: '1', title: 'x')),
            ),
          ],
          child: const MaterialApp(
            locale: Locale('ar'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: TawafSaiCounterPage(),
          ),
        ),
      );
      await tester.pump();
      await tester.pump();
      expect(find.text('بين الركن اليماني والحجر الأسود'), findsOneWidget);
      expect(find.textContaining('Yemeni'), findsNothing);
      expect(find.textContaining('Our Lord'), findsNothing);
    },
  );
}
