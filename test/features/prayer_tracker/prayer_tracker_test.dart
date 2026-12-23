import 'dart:io';

import 'package:eslamy/core/localization/app_localizations.dart';
import 'package:eslamy/features/prayer_times/presentation/controllers/prayer_times_providers.dart';
import 'package:eslamy/features/prayer_times/service/calculation_method.dart';
import 'package:eslamy/features/prayer_times/service/location_service.dart';
import 'package:eslamy/features/prayer_times/service/prayer_times_service.dart';
import 'package:eslamy/features/prayer_tracker/models/prayer_status.dart';
import 'package:eslamy/features/prayer_tracker/presentation/controllers/prayer_tracker_providers.dart';
import 'package:eslamy/features/prayer_tracker/presentation/pages/prayer_tracker_page.dart';
import 'package:eslamy/features/prayer_tracker/presentation/widgets/prayer_tracker_card.dart';
import 'package:eslamy/features/prayer_tracker/service/prayer_log_database.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite/sqflite.dart';

import '../../support/sqflite_ffi_setup.dart';

class _IdlePrayerTimes extends PrayerTimesNotifier {
  _IdlePrayerTimes([PrayerTimesState? initial])
    : super(PrayerTimesService(), LocationService()) {
    if (initial != null) state = initial;
  }

  @override
  Future<void> load({bool requestFreshLocation = false}) async {}
}

/// The database does real I/O, so let it run off the fake clock.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  final db = PrayerLogDatabase();
  final day = DateTime(2027, 2, 8);
  final dayBefore = DateTime(2027, 2, 7);

  setUpAll(() async {
    initSqfliteFfiForTests();
    final dir = Directory.systemTemp.createTempSync('prayer_tracker');
    addTearDown(() => dir.deleteSync(recursive: true));
    await databaseFactory.setDatabasesPath(dir.path);
  });

  setUp(() async {
    final raw = await db.database;
    await raw.delete('prayer_log');
    await raw.delete('qada_extra');
  });

  Future<PrayerTrackerState> state() async => PrayerTrackerState(
    log: await db.getLog(),
    extraQada: await db.getExtraQada(),
  );

  test('a status can be recorded, changed and cleared', () async {
    await db.setStatus(day, 'Fajr', PrayerStatus.prayed);
    await db.setStatus(day, 'Fajr', PrayerStatus.jamaah);
    expect((await state()).dayLog(day), {'Fajr': PrayerStatus.jamaah});
    await db.setStatus(day, 'Fajr', null);
    expect((await state()).dayLog(day), isEmpty);
  });

  test('making up a prayer uses the oldest missed day first, then the extra '
      'count, and never goes below zero', () async {
    await db.setStatus(day, 'Asr', PrayerStatus.missed);
    await db.setStatus(dayBefore, 'Asr', PrayerStatus.missed);
    await db.addExtraQada(['Asr', 'Isha'], 1);
    await db.addExtraQada(['Asr'], 1);
    expect((await state()).owed('Asr'), 4);
    expect((await state()).totalOwed, 5);

    await db.makeUpOne('Asr');
    expect((await state()).dayLog(dayBefore), {'Asr': PrayerStatus.madeUp});
    expect((await state()).dayLog(day), {'Asr': PrayerStatus.missed});

    for (var i = 0; i < 5; i++) {
      await db.makeUpOne('Asr');
    }
    expect((await state()).owed('Asr'), 0);
    expect((await state()).owed('Isha'), 1);
  });

  test('the streak counts complete days, and an unfinished today does not '
      'break it', () async {
    for (final prayer in trackedPrayers) {
      await db.setStatus(dayBefore, prayer, PrayerStatus.prayed);
    }
    await db.setStatus(day, 'Fajr', PrayerStatus.prayed);
    expect((await state()).streak(day), 1);

    for (final prayer in trackedPrayers) {
      await db.setStatus(day, prayer, PrayerStatus.excused);
    }
    expect((await state()).streak(day), 2);

    await db.setStatus(dayBefore, 'Isha', PrayerStatus.missed);
    expect((await state()).streak(day), 1);
  });

  test('before Fajr the day being tracked is still yesterday', () {
    final fajr = DateTime(2027, 2, 8, 5, 13);
    expect(trackingDay(DateTime(2027, 2, 8, 0, 30), fajr), dayBefore);
    expect(trackingDay(DateTime(2027, 2, 8, 5, 13), fajr), day);
    expect(trackingDay(DateTime(2027, 2, 8, 0, 30), null), day);
  });

  testWidgets('a tap on the home card records a prayer, and its header opens '
      'the tracker', (tester) async {
    final config = PrayerTimesConfig(
      latitude: 30.0444,
      longitude: 31.2357,
      method: calculationMethodById(5),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          prayerTimesProvider.overrideWith(
            (ref) => _IdlePrayerTimes(PrayerTimesState(config: config)),
          ),
        ],
        child: const MaterialApp(
          locale: Locale('ar'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: Column(children: [PrayerTrackerCard()])),
        ),
      ),
    );
    await _settle(tester);
    expect(find.text('0 / 5'), findsOneWidget);

    // Fajr of the day being tracked has always come in.
    await tester.tap(find.text('الفجر'));
    await _settle(tester);
    expect(find.text('1 / 5'), findsOneWidget);

    await tester.tap(find.text('1 / 5'));
    await _settle(tester);
    expect(find.byType(PrayerTrackerPage), findsOneWidget);
  });

  testWidgets('marking a prayer as missed adds it to the ones to make up', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          prayerTimesProvider.overrideWith((ref) => _IdlePrayerTimes()),
        ],
        child: const MaterialApp(
          locale: Locale('ar'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: PrayerTrackerPage(),
        ),
      ),
    );
    await _settle(tester);
    expect(find.text('ليس عليك صلوات مسجّلة للقضاء'), findsOneWidget);
    await tester.tap(find.text('تسجيل').first);
    await _settle(tester);
    await tester.tap(find.text('فاتتني'));
    await _settle(tester);
    expect(find.text('قضيت واحدة'), findsNWidgets(5));

    await tester.tap(find.text('إضافة أيام فائتة'));
    await _settle(tester);
    await tester.enterText(find.byType(TextField), '١٠');
    await tester.tap(find.text('إضافة'));
    await _settle(tester);
    expect(find.text('11'), findsOneWidget);
    expect(find.text('51'), findsOneWidget);
  });
}
