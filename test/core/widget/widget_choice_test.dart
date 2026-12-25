import 'package:eslamy/core/localization/app_localizations.dart';
import 'package:eslamy/core/widget/widget_content_kind.dart';
import 'package:eslamy/core/widget/widget_sync_bootstrapper.dart';
import 'package:eslamy/features/duas/presentation/controllers/azkar_providers.dart';
import 'package:eslamy/features/quran/presentation/controllers/quran_providers.dart';
import 'package:eslamy/features/settings/presentation/controllers/widget_preferences_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/sqflite_ffi_setup.dart';

/// The real controller without the database behind it.
class _Preferences extends WidgetPreferencesController {
  @override
  Future<List<WidgetContentKind>> build() async => WidgetContentKind.values;

  @override
  Future<void> setEnabledKinds(List<WidgetContentKind> kinds) async =>
      state = AsyncData(kinds);
}

class _TurnSeconds extends WidgetTurnSecondsController {
  @override
  Future<int> build() async => 30;

  @override
  Future<void> choose(int seconds) async => state = AsyncData(seconds);
}

void main() {
  setUpAll(initSqfliteFfiForTests);

  testWidgets('a choice made on a page above the shell reaches the home-screen '
      'widget at once', (tester) async {
    final sent = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('home_widget'),
      (call) async {
        if (call.method == 'saveWidgetData' &&
            const {
              'widget_enabled_kinds',
              'widget_turn_seconds',
            }.contains(call.arguments['id'])) {
          sent.add(call.arguments['data'] as String);
        }
        if (call.method == 'updateWidget') sent.add('update');
        return true;
      },
    );
    late WidgetRef ref;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          widgetPreferencesProvider.overrideWith(_Preferences.new),
          widgetTurnSecondsProvider.overrideWith(_TurnSeconds.new),
          ayahOfTheDayProvider.overrideWith((ref) => throw 'offline'),
          duaOfTheDayProvider.overrideWith((ref) => throw 'offline'),
        ],
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: WidgetSyncBootstrapper(),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    tester
        .state<NavigatorState>(find.byType(Navigator))
        .push(
          MaterialPageRoute(
            builder:
                (_) => Consumer(
                  builder: (_, r, _) {
                    ref = r;
                    return Text('${r.watch(widgetPreferencesProvider).value}');
                  },
                ),
          ),
        );
    await tester.pumpAndSettle();
    sent.clear();

    await ref
        .read(widgetPreferencesProvider.notifier)
        .toggle(WidgetContentKind.prayer);
    await tester.pump();
    expect(sent.take(2), ['ayah,dua,hijri', 'update']);

    await tester.pumpAndSettle();
    sent.clear();
    await ref.read(widgetTurnSecondsProvider.notifier).choose(0);
    await tester.pump();
    expect(sent.take(2), ['0', 'update']);
  });
}
