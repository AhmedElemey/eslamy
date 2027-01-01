import 'package:eslamy/core/localization/app_localizations.dart';
import 'package:eslamy/features/settings/presentation/pages/settings_page.dart';
import 'package:eslamy/features/settings/service/settings_database.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/sqflite_ffi_setup.dart';

void main() {
  setUpAll(initSqfliteFfiForTests);

  testWidgets('schedule asks for a time, and the button then shows it', (
    tester,
  ) async {
    final scheduled = <MethodCall>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('dexterous.com/flutter/local_notifications'),
      (call) async {
        if (call.method == 'zonedSchedule') scheduled.add(call);
        return call.method == 'initialize' ? true : null;
      },
    );
    tester.view.physicalSize = const Size(1200, 4000);
    addTearDown(tester.view.reset);
    Future<void> settle() async {
      for (var i = 0; i < 6; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 40)),
        );
        await tester.pump(const Duration(milliseconds: 300));
      }
    }

    await tester.runAsync(() => SettingsDatabase().setValue('werd_time', ''));
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          locale: Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: SettingsPage(),
        ),
      ),
    );
    await settle();
    final l10n = lookupAppLocalizations(const Locale('en'));
    expect(find.text(l10n.pickTime), findsOneWidget);

    await tester.tap(find.text(l10n.scheduleButton));
    await settle();
    await tester.tap(find.text('OK'));
    await settle();

    final saved = await tester.runAsync(SettingsDatabase().getWerdTime);
    expect(saved, isNotNull);
    expect(find.text(l10n.pickTime), findsNothing);
    final shown =
        '${saved!.hour.toString().padLeft(2, '0')}:${saved.minute.toString().padLeft(2, '0')}';
    expect(find.text(shown), findsOneWidget);
    expect(
      (scheduled.single.arguments as Map)['body'],
      l10n.notificationChannelDailyWerdDescription,
    );
  });
}
