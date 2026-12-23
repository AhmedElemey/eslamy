import 'package:eslamy/core/localization/app_localizations.dart';
import 'package:eslamy/features/prayer_times/service/calculation_method.dart';
import 'package:eslamy/features/prayer_times/service/prayer_times_service.dart';
import 'package:eslamy/features/ramadan/models/ramadan_schedule.dart';
import 'package:eslamy/features/ramadan/presentation/controllers/ramadan_providers.dart';
import 'package:eslamy/features/ramadan/presentation/pages/ramadan_page.dart';
import 'package:eslamy/features/prayer_times/presentation/controllers/prayer_times_providers.dart';
import 'package:eslamy/features/prayer_times/service/location_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/sqflite_ffi_setup.dart';

class _IdlePrayerTimes extends PrayerTimesNotifier {
  _IdlePrayerTimes() : super(PrayerTimesService(), LocationService());

  @override
  Future<void> load({bool requestFreshLocation = false}) async {}
}

PrayerTimesConfig _config({int adjustment = 0}) => PrayerTimesConfig(
  latitude: 30.0444,
  longitude: 31.2357,
  method: calculationMethodById(5),
  hijriAdjustment: adjustment,
);

RamadanSchedule _around(DateTime now, {int adjustment = 0}) =>
    RamadanSchedule.around(
      now,
      _config(adjustment: adjustment),
      imsakMinutes: 10,
    );

void main() {
  test('before Ramadan it is the coming one', () {
    final now = DateTime(2026, 12, 23, 14);
    final schedule = _around(now);
    expect(schedule.hijriYear, 1448);
    expect(schedule.days.first.date, DateTime(2027, 2, 8));
    // Umm al-Qura has Eid on 9 March 2027, so the month has 29 days.
    expect(schedule.days.last.date, DateTime(2027, 3, 8));
    expect(schedule.days, hasLength(29));
    expect(schedule.daysUntilStart(now), 47);
    expect(schedule.nextMoment(now), isNull);
    expect(schedule.dayOn(now), isNull);
  });

  test('after Eid it is next year\'s', () {
    expect(_around(DateTime(2027, 3, 9, 12)).hijriYear, 1449);
  });

  test('imsak is ten minutes before Fajr', () {
    final day = _around(DateTime(2027, 2, 8)).days.first;
    expect(
      day.times['Fajr']!.difference(day.imsak),
      const Duration(minutes: 10),
    );
  });

  test('counts down to imsak, then iftar, then the next imsak', () {
    final schedule = _around(DateTime(2027, 2, 8));
    final [first, second, ...] = schedule.days;
    void expectNext(DateTime now, RamadanMoment moment, DateTime time) {
      expect(schedule.nextMoment(now), (moment: moment, time: time));
    }

    const second1 = Duration(seconds: 1);
    // The evening before the first fast.
    expectNext(DateTime(2027, 2, 7, 23, 55), RamadanMoment.imsak, first.imsak);
    expect(schedule.nextMoment(DateTime(2027, 2, 7, 6)), isNull);
    expectNext(first.imsak.subtract(second1), RamadanMoment.imsak, first.imsak);
    expectNext(first.imsak, RamadanMoment.iftar, first.iftar);
    expectNext(first.iftar.subtract(second1), RamadanMoment.iftar, first.iftar);
    expectNext(first.iftar, RamadanMoment.imsak, second.imsak);
    expect(schedule.nextMoment(schedule.days.last.iftar), isNull);
    expect(schedule.dayOn(schedule.days.last.iftar)?.number, 29);
  });

  test('moving the start keeps the length of the month', () {
    final early = _around(DateTime(2027, 1, 20), adjustment: 1);
    expect(early.days.first.date, DateTime(2027, 2, 7));
    expect(early.days, hasLength(29));
    final late = _around(DateTime(2027, 1, 20), adjustment: -1);
    expect(late.days.first.date, DateTime(2027, 2, 9));
  });

  for (final locale in ['ar', 'en', 'it']) {
    testWidgets('the imsakiya fits a narrow phone in $locale', (tester) async {
      initSqfliteFfiForTests();
      tester.view.physicalSize = const Size(320, 2600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            prayerTimesProvider.overrideWith((ref) => _IdlePrayerTimes()),
            ramadanScheduleProvider.overrideWithValue(
              _around(DateTime(2026, 12, 23)),
            ),
          ],
          child: MaterialApp(
            locale: Locale(locale),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const MediaQuery(
              data: MediaQueryData(textScaler: TextScaler.linear(1.25)),
              child: RamadanPage(),
            ),
          ),
        ),
      );
      // The settings are read with real I/O, off the test's fake clock.
      for (var i = 0; i < 10; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await tester.pump();
      }
      expect(tester.takeException(), isNull);
      expect(find.text('29'), findsOneWidget);
    });
  }
}
