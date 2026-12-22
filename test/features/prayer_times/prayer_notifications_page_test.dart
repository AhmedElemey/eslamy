import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite/sqflite.dart';

import 'package:eslamy/core/localization/app_localizations.dart';
import 'package:eslamy/core/network/request_controller.dart';
import 'package:eslamy/core/notifications/prayer_alert_preferences.dart';
import 'package:eslamy/features/prayer_times/presentation/controllers/prayer_times_providers.dart';
import 'package:eslamy/features/prayer_times/presentation/pages/prayer_notifications_page.dart';
import 'package:eslamy/features/prayer_times/service/location_service.dart';
import 'package:eslamy/features/prayer_times/service/prayer_times_service.dart';
import 'package:eslamy/features/settings/service/settings_database.dart';

import '../../support/sqflite_ffi_setup.dart';

/// Counts reschedule requests instead of touching the network or platform.
class _FakeNotifier extends PrayerTimesNotifier {
  _FakeNotifier()
    : super(
        PrayerTimesService(requests: RequestController(Dio())),
        LocationService(),
      );

  int reschedules = 0;

  @override
  Future<void> load({bool requestFreshLocation = false}) async {}

  @override
  Future<void> applyAlertPreferencesChange() async => reschedules++;
}

void main() {
  setUpAll(() async {
    initSqfliteFfiForTests();
    // Its own folder: settings_database_test.dart deletes and writes the
    // default settings.db, and test files run in parallel.
    final dir = Directory.systemTemp.createTempSync('prayer_notifications');
    addTearDown(() => dir.deleteSync(recursive: true));
    await databaseFactory.setDatabasesPath(dir.path);
  });

  testWidgets('saves and applies the reminder and a prayer\'s alert', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    const notifications = MethodChannel(
      'dexterous.com/flutter/local_notifications',
    );
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      notifications,
      (call) async => true,
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        notifications,
        null,
      ),
    );
    late _FakeNotifier notifier;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          prayerTimesProvider.overrideWith((ref) => notifier = _FakeNotifier()),
        ],
        child: const MaterialApp(
          locale: Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: PrayerNotificationsPage(),
        ),
      ),
    );
    // The settings database does real I/O, so let it run off the fake clock.
    Future<void> settle() async {
      for (var i = 0; i < 10; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await tester.pump(const Duration(milliseconds: 50));
      }
    }

    await settle();
    final oneMinute = tester.widget<ChoiceChip>(
      find.widgetWithText(ChoiceChip, '1 minute'),
    );
    expect(oneMinute.selected, isTrue);

    await tester.tap(find.text('15 minutes'));
    await settle();
    await tester.tap(find.byIcon(Icons.notifications_off_outlined).first);
    await settle();

    final saved = await tester.runAsync(
      SettingsDatabase().getPrayerAlertPreferences,
    );
    expect(saved!.reminderMinutes, 15);
    expect(saved.modeFor('Fajr'), PrayerAlertMode.off);
    expect(saved.modeFor('Dhuhr'), PrayerAlertMode.adhan);
    expect(notifier.reschedules, 2);
  });
}
