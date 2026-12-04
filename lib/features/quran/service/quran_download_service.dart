import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'quran_audio_service.dart';

/// One reciter's downloaded surahs, as found on disk.
@immutable
class ReciterDownloads {
  const ReciterDownloads({
    required this.reciterKey,
    required this.surahs,
    required this.totalBytes,
  });

  final String reciterKey;

  /// Downloaded surah numbers (1-114), ascending.
  final List<int> surahs;
  final int totalBytes;
}

/// Saves whole-surah recitations to the device so they play with no
/// internet connection. Files live at
/// `<app support>/quran_audio/<reciterKey>/<NNN>.mp3`;
/// [QuranAudioService.getChapterAudioUrl] plays from there whenever a file
/// exists, so every player (chapter page, mini-player, skip next/previous)
/// goes offline without its own logic.
class QuranDownloadService {
  QuranDownloadService._();

  static const String _folderName = 'quran_audio';
  static const String _partialSuffix = '.part';

  /// Overridable in tests so no platform channel is needed.
  @visibleForTesting
  static Future<Directory> Function() rootDirectoryProvider =
      _defaultRootDirectory;

  static Dio? _dio;
  static Dio get _client =>
      _dio ??= Dio(
        BaseOptions(
          connectTimeout: const Duration(seconds: 30),
          // A long surah is 100+ MB: never time out a download that is
          // still receiving data.
          receiveTimeout: const Duration(minutes: 2),
        ),
      );

  static Future<Directory> _defaultRootDirectory() async {
    final base = await getApplicationSupportDirectory();
    return Directory(p.join(base.path, _folderName));
  }

  static String _fileName(int surah) =>
      '${surah.toString().padLeft(3, '0')}.mp3';

  static Future<File> _fileFor(String reciterKey, int surah) async {
    final root = await rootDirectoryProvider();
    return File(p.join(root.path, reciterKey, _fileName(surah)));
  }

  /// The downloaded file for [surah] by [reciterKey], or null when it has
  /// not been downloaded. Never throws: if storage can't be reached the
  /// caller just streams instead.
  static Future<File?> downloadedFile(String reciterKey, int surah) async {
    try {
      final file = await _fileFor(reciterKey, surah);
      if (await file.exists() && await file.length() > 0) return file;
    } catch (e) {
      debugPrint('Offline audio lookup failed: $e');
    }
    return null;
  }

  /// Downloads [surah] by [reciterKey]. Writes to a `.part` file first and
  /// renames it only once complete, so an interrupted download is never
  /// mistaken for a playable file.
  static Future<File> download(
    String reciterKey,
    int surah, {
    void Function(int received, int total)? onProgress,
    CancelToken? cancelToken,
  }) async {
    final target = await _fileFor(reciterKey, surah);
    await target.parent.create(recursive: true);
    final partial = File('${target.path}$_partialSuffix');
    final url = QuranAudioService.getRemoteChapterAudioUrl(
      surah,
      reciterId: reciterKey,
    );
    try {
      await _client.download(
        url,
        partial.path,
        cancelToken: cancelToken,
        onReceiveProgress: onProgress,
        deleteOnError: true,
      );
      return await partial.rename(target.path);
    } catch (_) {
      if (await partial.exists()) await partial.delete();
      rethrow;
    }
  }

  /// Removes one downloaded surah. Missing files are ignored.
  static Future<void> delete(String reciterKey, int surah) async {
    final file = await _fileFor(reciterKey, surah);
    if (await file.exists()) await file.delete();
  }

  /// Removes every downloaded surah of [reciterKey].
  static Future<void> deleteReciter(String reciterKey) async {
    final root = await rootDirectoryProvider();
    final dir = Directory(p.join(root.path, reciterKey));
    if (await dir.exists()) await dir.delete(recursive: true);
  }

  /// Everything downloaded, grouped by reciter. Reciters with no complete
  /// files are left out.
  static Future<List<ReciterDownloads>> listDownloads() async {
    final root = await rootDirectoryProvider();
    if (!await root.exists()) return const [];
    final result = <ReciterDownloads>[];
    await for (final entity in root.list()) {
      if (entity is! Directory) continue;
      final surahs = <int>[];
      var bytes = 0;
      await for (final f in entity.list()) {
        if (f is! File) continue;
        final name = p.basename(f.path);
        final match = RegExp(r'^(\d{3})\.mp3$').firstMatch(name);
        if (match == null) continue;
        final surah = int.parse(match.group(1)!);
        if (surah < 1 || surah > 114) continue;
        surahs.add(surah);
        bytes += await f.length();
      }
      if (surahs.isEmpty) continue;
      surahs.sort();
      result.add(
        ReciterDownloads(
          reciterKey: p.basename(entity.path),
          surahs: surahs,
          totalBytes: bytes,
        ),
      );
    }
    result.sort((a, b) => a.reciterKey.compareTo(b.reciterKey));
    return result;
  }
}

/// "12.3 MB"-style size label.
String formatBytes(int bytes) {
  if (bytes < 1024) return '$bytes B';
  const units = ['KB', 'MB', 'GB'];
  var value = bytes / 1024;
  var unit = 0;
  while (value >= 1024 && unit < units.length - 1) {
    value /= 1024;
    unit++;
  }
  final digits = value >= 100 ? 0 : 1;
  return '${value.toStringAsFixed(digits)} ${units[unit]}';
}
