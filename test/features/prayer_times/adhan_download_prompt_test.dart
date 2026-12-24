import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite/sqflite.dart';

import 'package:eslamy/core/localization/app_localizations.dart';
import 'package:eslamy/core/notifications/adhan_downloads.dart';
import 'package:eslamy/core/notifications/adhan_sound.dart';
import 'package:eslamy/features/prayer_times/presentation/controllers/prayer_times_providers.dart';
import 'package:eslamy/features/prayer_times/presentation/widgets/adhan_download_prompt.dart';
import 'package:eslamy/features/prayer_times/service/location_service.dart';
import 'package:eslamy/features/prayer_times/service/prayer_times_service.dart';
import 'package:eslamy/features/settings/service/settings_database.dart';

import '../../support/sqflite_ffi_setup.dart';

class _FakeNotifier extends PrayerTimesNotifier {
  _FakeNotifier() : super(PrayerTimesService(), LocationService());

  @override
  Future<void> load({bool requestFreshLocation = false}) async {}

  @override
  Future<void> get permissionsAsked async {}
}

class _Offline implements HttpClientAdapter {
  final requests = <String>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add('${options.uri}');
    return ResponseBody.fromString('', 503);
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  const notifications = MethodChannel(
    'dexterous.com/flutter/local_notifications',
  );
  var allowed = true;
  late _Offline cdn;

  late Directory dir;

  setUpAll(() async {
    initSqfliteFfiForTests();
    // Its own folder, as test files run in parallel.
    dir = Directory.systemTemp.createTempSync('adhan_prompt');
    addTearDown(() => dir.deleteSync(recursive: true));
    await databaseFactory.setDatabasesPath(dir.path);
  });

  setUp(() {
    final messenger =
        TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(notifications, (call) async => allowed);
    messenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (_) async => dir.path,
    );
    cdn = _Offline();
    AdhanDownloads.dioOverride = Dio()..httpClientAdapter = cdn;
    addTearDown(() => AdhanDownloads.dioOverride = null);
  });

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 10; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  Future<void> open(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        key: UniqueKey(),
        overrides: [prayerTimesProvider.overrideWith((_) => _FakeNotifier())],
        child: const MaterialApp(
          locale: Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: AdhanDownloadPrompt(),
        ),
      ),
    );
    await settle(tester);
  }

  testWidgets('asks once; a yes keeps trying what is still missing', (
    tester,
  ) async {
    await tester.runAsync(
      () => SettingsDatabase().setValue('adhan_downloads', ''),
    );
    allowed = false;
    await open(tester);
    expect(find.text('Download'), findsNothing);

    allowed = true;
    await open(tester);
    expect(cdn.requests, isEmpty);
    await tester.tap(find.text('Download'));
    await settle(tester);
    final all = [
      for (final voice in AdhanVoice.values)
        if (!voice.isBundled) voice.url,
    ];
    expect(cdn.requests, all);

    await open(tester);
    expect(find.text('Download'), findsNothing);
    expect(cdn.requests, [...all, ...all]);
  });

  testWidgets('a no downloads nothing and is not asked again', (tester) async {
    await tester.runAsync(
      () => SettingsDatabase().setValue('adhan_downloads', ''),
    );
    await open(tester);
    await tester.tap(find.text('Not now'));
    await settle(tester);
    await open(tester);
    expect(find.byType(AlertDialog), findsNothing);
    expect(cdn.requests, isEmpty);
  });
}
