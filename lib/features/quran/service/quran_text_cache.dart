import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';

/// Keeps translations and tafsir that were downloaded once, so they can be
/// read again without internet. They are published texts that don't change.
class QuranTextCache {
  const QuranTextCache();

  Future<File> _file(String key) async {
    final root = await getApplicationSupportDirectory();
    final name = key.replaceAll(RegExp('[^A-Za-z0-9._-]'), '_');
    return File(join(root.path, 'quran_texts', '$name.json'));
  }

  Future<Object?> read(String key) async {
    try {
      final file = await _file(key);
      if (!await file.exists()) return null;
      return jsonDecode(await file.readAsString());
    } catch (e) {
      debugPrint('Quran text cache: could not read $key: $e');
      return null;
    }
  }

  Future<void> write(String key, Object? value) async {
    try {
      final file = await _file(key);
      await file.parent.create(recursive: true);
      // Renamed into place so an interrupted write can't leave half a file.
      final partial = File('${file.path}.part');
      await partial.writeAsString(jsonEncode(value), flush: true);
      await partial.rename(file.path);
    } catch (e) {
      debugPrint('Quran text cache: could not write $key: $e');
    }
  }
}
