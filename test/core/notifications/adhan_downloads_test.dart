import 'dart:io';

import 'package:dio/dio.dart';
import 'package:eslamy/core/notifications/adhan_downloads.dart';
import 'package:eslamy/core/notifications/adhan_sound.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeCdn implements HttpClientAdapter {
  _FakeCdn(this.bytes);

  final Uint8List bytes;
  final requests = <Uri>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options.uri);
    return ResponseBody.fromBytes(bytes, 200);
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const voice = AdhanVoice.nafees;
  const full = AdhanSound(voice: voice);
  const takbeer = AdhanSound(voice: voice, length: AdhanLength.takbeer);

  _FakeCdn serve(int size) {
    final cdn = _FakeCdn(
      Uint8List.fromList(List.generate(size, (i) => i % 251)),
    );
    AdhanDownloads.dioOverride = Dio()..httpClientAdapter = cdn;
    addTearDown(() => AdhanDownloads.dioOverride = null);
    return cdn;
  }

  setUp(() {
    final dir = Directory.systemTemp.createTempSync('adhan_downloads');
    addTearDown(() => dir.deleteSync(recursive: true));
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (_) async => dir.path,
        );
  });

  test('saves the recording and its opening takbeer, once', () async {
    final cdn = serve(voice.takbeerEnd + 5000);
    expect(await AdhanDownloads.isReady(voice), isFalse);
    await Future.wait([
      AdhanDownloads.ensure(voice),
      AdhanDownloads.ensure(voice),
    ]);
    await AdhanDownloads.ensure(voice);

    expect(cdn.requests, [Uri.parse(voice.url!)]);
    expect(await AdhanDownloads.isReady(voice), isTrue);
    expect(await (await AdhanDownloads.file(full)).readAsBytes(), cdn.bytes);
    expect(
      await (await AdhanDownloads.file(takbeer)).readAsBytes(),
      cdn.bytes.sublist(voice.takbeerStart, voice.takbeerEnd),
    );
  });

  test('something too short to be an adhan is not kept', () async {
    serve(300);
    await expectLater(AdhanDownloads.ensure(voice), throwsFormatException);
    expect(await AdhanDownloads.isReady(voice), isFalse);
  });

  test('the bundled voice needs no download', () async {
    final cdn = serve(300);
    await AdhanDownloads.ensure(AdhanVoice.alafasy);
    expect(cdn.requests, isEmpty);
  });
}
