import 'package:eslamy/core/localization/app_localizations.dart';
import 'package:eslamy/features/settings/presentation/pages/settings_page.dart';
import 'package:eslamy/features/settings/service/settings_database.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/sqflite_ffi_setup.dart';

void main() {
  setUpAll(initSqfliteFfiForTests);

  testWidgets('one drag takes the text size from the smallest to the largest', (
    tester,
  ) async {
    Future<void> settle() async {
      for (var i = 0; i < 6; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 40)),
        );
        await tester.pump(const Duration(milliseconds: 300));
      }
    }

    await tester.runAsync(
      () => SettingsDatabase().setValue('text_size_delta', '0'),
    );
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          locale: Locale('ar'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: SettingsPage(),
        ),
      ),
    );
    await settle();
    double value() => tester.widget<Slider>(find.byType(Slider)).value;
    expect(value(), 0);
    final r = tester.getRect(find.byType(Slider));
    await tester.timedDragFrom(
      r.centerRight - const Offset(24, 0),
      Offset(-r.width * .9, 0),
      const Duration(milliseconds: 600),
    );
    await settle();
    expect(value(), 3);
    final saved = await tester.runAsync(
      () => SettingsDatabase().getValue('text_size_delta'),
    );
    expect(saved, '10');
  });
}
