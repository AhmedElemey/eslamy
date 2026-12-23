import 'package:eslamy/core/localization/app_localizations.dart';
import 'package:eslamy/core/network/connectivity_provider.dart';
import 'package:eslamy/features/network/presentation/pages/no_network_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('continue offline returns to the page underneath', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          connectivityProvider.overrideWith((ref) => Stream.value(false)),
        ],
        child: MaterialApp(
          locale: const Locale('ar'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder:
                (context) => TextButton(
                  onPressed:
                      () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const NoNetworkPage(),
                        ),
                      ),
                  child: const Text('home'),
                ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('home'));
    await tester.pumpAndSettle();
    expect(find.byType(NoNetworkPage), findsOneWidget);

    await tester.tap(find.text('متابعة بدون إنترنت'));
    await tester.pumpAndSettle();
    expect(find.byType(NoNetworkPage), findsNothing);
    expect(find.text('home'), findsOneWidget);
  });
}
