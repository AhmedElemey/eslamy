import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:eslamy/core/localization/app_localizations.dart';
import 'package:eslamy/features/names_of_allah/presentation/pages/names_of_allah_page.dart';
import 'package:eslamy/features/quran/presentation/controllers/quran_providers.dart';

void main() {
  testWidgets('finds a name typed without diacritics', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          currentMediaItemProvider.overrideWith((ref) => Stream.value(null)),
        ],
        child: const MaterialApp(
          locale: Locale('ar'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: NamesOfAllahPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'الودود');
    await tester.pump();

    expect(find.text('الْوَدُودُ'), findsOneWidget);
    expect(find.text('48'), findsOneWidget);
    expect(find.text('الْمَلِكُ'), findsNothing);
  });
}
