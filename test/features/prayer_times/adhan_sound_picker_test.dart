import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite/sqflite.dart';

import 'package:eslamy/core/localization/app_localizations.dart';
import 'package:eslamy/core/notifications/adhan_downloads.dart';
import 'package:eslamy/core/notifications/adhan_sound.dart';
import 'package:eslamy/features/prayer_times/presentation/widgets/adhan_sound_picker.dart';

import '../../support/sqflite_ffi_setup.dart';

class _FakeCdn implements HttpClientAdapter {
  final requests = <String>[];
  bool online = true;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add('${options.uri}');
    return online
        ? ResponseBody.fromBytes(Uint8List(700000), 200)
        : ResponseBody.fromString('', 503);
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  late Directory dir;

  setUpAll(() async {
    initSqfliteFfiForTests();
    // Its own folder, as test files run in parallel.
    dir = Directory.systemTemp.createTempSync('adhan_picker');
    addTearDown(() => dir.deleteSync(recursive: true));
    await databaseFactory.setDatabasesPath(dir.path);
  });

  testWidgets('asks before the first download, then brings every voice', (
    tester,
  ) async {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (_) async => dir.path,
    );
    final cdn = _FakeCdn();
    AdhanDownloads.dioOverride = Dio()..httpClientAdapter = cdn;
    addTearDown(() => AdhanDownloads.dioOverride = null);
    final chosen = <AdhanVoice>[];
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: SingleChildScrollView(
            child: AdhanSoundPicker(
              sound: const AdhanSound(),
              onChanged: (sound) => chosen.add(sound.voice),
            ),
          ),
        ),
      ),
    );
    // Each step of the file work needs a real wait and a pump.
    Future<void> settle(int steps) async {
      for (var i = 0; i < steps; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await tester.pump(const Duration(milliseconds: 50));
      }
    }

    Future<void> tap(String text) async {
      await tester.tap(find.text(text));
      await settle(15);
    }

    // The one that comes with the app needs no question.
    await tap('Mishary Alafasy');
    expect(find.byType(AlertDialog), findsNothing);
    expect(chosen, [AdhanVoice.alafasy]);

    await tap('Ahmad al-Nafees');
    await tap('Not now');
    expect(cdn.requests, isEmpty);
    expect(chosen, [AdhanVoice.alafasy]);

    cdn.online = false;
    await tap('Ahmad al-Nafees');
    await tap('Download');
    expect(cdn.requests, [AdhanVoice.nafees.url]);
    expect(find.textContaining("Couldn't download"), findsOneWidget);
    expect(chosen, [AdhanVoice.alafasy]);

    cdn
      ..online = true
      ..requests.clear();
    await tap('Ahmad al-Nafees');
    expect(find.byType(AlertDialog), findsNothing);
    expect(chosen.last, AdhanVoice.nafees);
    expect(cdn.requests.first, AdhanVoice.nafees.url);
    final downloads = AdhanVoice.values.length - 1;
    for (var i = 0; i < 20 && cdn.requests.length < downloads; i++) {
      await settle(5);
    }
    expect(cdn.requests.toSet(), {
      for (final voice in AdhanVoice.values)
        if (!voice.isBundled) voice.url,
    });
    expect(cdn.requests, hasLength(downloads));
  });
}
