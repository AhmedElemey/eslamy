import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite/sqflite.dart';

import 'package:eslamy/core/localization/app_localizations.dart';
import 'package:eslamy/core/notifications/adhan_sound.dart';
import 'package:eslamy/core/notifications/prayer_alert_preferences.dart';
import 'package:eslamy/features/prayer_times/presentation/controllers/prayer_times_providers.dart';
import 'package:eslamy/features/prayer_times/presentation/pages/prayer_notifications_page.dart';
import 'package:eslamy/features/prayer_times/service/location_service.dart';
import 'package:eslamy/features/prayer_times/service/prayer_times_service.dart';
import 'package:eslamy/features/settings/service/settings_database.dart';

import '../../support/sqflite_ffi_setup.dart';

/// Counts reschedule requests instead of touching the network or platform.
class _FakeNotifier extends PrayerTimesNotifier {
  _FakeNotifier() : super(PrayerTimesService(), LocationService());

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
    tester.view.physicalSize = const Size(412, 1600);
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
    await tester.ensureVisible(
      find.byIcon(Icons.notifications_off_outlined).first,
    );
    await tester.pump();
    await tester.tap(find.byIcon(Icons.notifications_off_outlined).first);
    await settle();

    final saved = await tester.runAsync(
      SettingsDatabase().getPrayerAlertPreferences,
    );
    expect(saved!.reminderMinutes, 15);
    expect(saved.modeFor('Fajr'), PrayerAlertMode.off);
    expect(saved.modeFor('Dhuhr'), PrayerAlertMode.adhan);
    expect(notifier.reschedules, 2);

    // One adhan for every prayer, and another for Dhuhr only.
    await tester.tap(find.text('Mishary Alafasy · Full adhan').first);
    await settle();
    await tester.tap(find.text('Takbeer only'));
    await settle();
    await tester.tapAt(const Offset(200, 20)); // Closes the sheet.
    await settle();
    // The first is the general one, the second Dhuhr's, as Fajr is off.
    await tester.tap(find.text('Mishary Alafasy · Takbeer only').at(1));
    await settle();
    expect(find.text('Dhuhr adhan'), findsOneWidget);
    await tester.tap(find.text('Same as the other prayers'));
    await settle();
    await tester.tap(find.text('Full adhan').last);
    await settle();

    final sounds = await tester.runAsync(
      SettingsDatabase().getPrayerAlertPreferences,
    );
    const takbeer = AdhanSound(length: AdhanLength.takbeer);
    expect(sounds!.sound, takbeer);
    expect(sounds.prayerSounds, {'Dhuhr': const AdhanSound()});
    expect(sounds.soundFor('Asr'), takbeer);
    expect(notifier.reschedules, 5);
  });
}
