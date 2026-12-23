import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:eslamy/core/localization/app_localizations.dart';
import 'package:eslamy/features/quran/presentation/controllers/quran_providers.dart';
import 'package:eslamy/features/zakat/presentation/pages/zakat_page.dart';

void main() {
  Future<void> open(WidgetTester tester) async {
    tester.view.physicalSize = const Size(400, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        key: UniqueKey(),
        overrides: [
          currentMediaItemProvider.overrideWith((ref) => Stream.value(null)),
        ],
        child: const MaterialApp(
          locale: Locale('ar'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: ZakatPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  String due(WidgetTester tester) =>
      tester.widget<Text>(find.byKey(const ValueKey('zakatDue'))).data!;

  testWidgets('answers as the person types and remembers it', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await open(tester);
    expect(find.byKey(const ValueKey('zakatDue')), findsNothing);

    await tester.enterText(find.byKey(const ValueKey('goldPrice21')), '١٠٠');
    await tester.enterText(find.byKey(const ValueKey('cash')), '100,000');
    await tester.pump();
    expect(due(tester), '2,500');

    await open(tester);
    expect(due(tester), '2,500');

    await tester.tap(find.byIcon(Icons.refresh_rounded));
    await tester.pump();
    expect(find.byKey(const ValueKey('zakatDue')), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
