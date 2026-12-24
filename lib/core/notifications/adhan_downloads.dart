import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'adhan_sound.dart';
import 'prayer_alert_preferences.dart';

/// Fetches the adhans that don't come with the app, once each, so that they
/// play without internet afterwards. AdhanSoundProvider.kt gives them to the
/// system from the same folder.
class AdhanDownloads {
  AdhanDownloads._();

  @visibleForTesting
  static Dio? dioOverride;

  static final _running = <AdhanVoice, Future<void>>{};

  static Future<File> file(AdhanSound sound) async {
    final support = await getApplicationSupportDirectory();
    return File(p.join(support.path, 'adhan', sound.fileName));
  }

  static Future<bool> isReady(AdhanVoice voice) async {
    if (voice.isBundled) return true;
    for (final length in AdhanLength.values) {
      final recording = await file(AdhanSound(voice: voice, length: length));
      if (!recording.existsSync()) return false;
    }
    return true;
  }

  /// Downloads [voice] unless it is already on the phone. Throws if that
  /// fails.
  static Future<void> ensure(AdhanVoice voice) =>
      _running[voice] ??= _ensure(voice).whenComplete(() {
        // A block, so as not to return the removed future: whenComplete would
        // wait for it, and it is the very future being completed.
        _running.remove(voice);
      });

  /// About how much [ensureAll] downloads on a new phone.
  static const totalMegabytes = 20;

  /// Downloads every voice this phone lacks, one after the other.
  static Future<void> ensureAll() => _tryEach(AdhanVoice.values);

  /// Brings back whatever [preferences] use and this phone lacks, e.g. after
  /// restoring a backup. Until then the bundled adhan plays in its place.
  static Future<void> ensureFor(PrayerAlertPreferences preferences) async {
    if (defaultTargetPlatform != TargetPlatform.android) return;
    await _tryEach({
      preferences.sound.voice,
      for (final sound in preferences.prayerSounds.values) sound.voice,
    });
  }

  static Future<void> _tryEach(Iterable<AdhanVoice> voices) async {
    for (final voice in voices) {
      try {
        await ensure(voice);
      } catch (e) {
        debugPrint('Adhan download failed: $e');
      }
    }
  }

  static Future<void> _ensure(AdhanVoice voice) async {
    if (await isReady(voice)) return;
    final dio =
        dioOverride ??
        Dio(
          BaseOptions(
            connectTimeout: const Duration(seconds: 20),
            receiveTimeout: const Duration(seconds: 30),
          ),
        );
    final response = await dio.get<List<int>>(
      voice.url!,
      options: Options(responseType: ResponseType.bytes),
    );
    final bytes = response.data ?? const [];
    // A login page of a public Wi-Fi, say, is not an adhan.
    if (bytes.length <= voice.takbeerEnd) {
      throw const FormatException('Not an adhan recording');
    }
    // MP3 is a run of independent frames, so a part of it plays on its own.
    await _write(
      await file(AdhanSound(voice: voice, length: AdhanLength.takbeer)),
      bytes.sublist(voice.takbeerStart, voice.takbeerEnd),
    );
    await _write(await file(AdhanSound(voice: voice)), bytes);
  }

  /// Through a temporary file, so that a half-written one is never played.
  static Future<void> _write(File target, List<int> bytes) async {
    await target.parent.create(recursive: true);
    final part = File('${target.path}.part');
    await part.writeAsBytes(bytes, flush: true);
    await part.rename(target.path);
  }
}
