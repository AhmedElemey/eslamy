import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../models/quran_models.dart';

/// The whole Quran text, bundled with the app so reading never needs the
/// internet. See assets/data/NOTICE.md for where the text comes from.
class QuranText {
  QuranText._(this._surahs, this._ayahs, this._firstIndex);

  factory QuranText.fromJson(Map<String, dynamic> json) {
    final surahs = <QuranChapter>[];
    final ayahs = <QuranVerse>[];
    final firstIndex = <int>[];
    final rows = json['ayahs'] as List<dynamic>;
    for (final raw in json['surahs'] as List<dynamic>) {
      final surah = raw as List<dynamic>;
      final number = surahs.length + 1;
      final count = surah[4] as int;
      firstIndex.add(ayahs.length);
      for (var i = 1; i <= count; i++) {
        final row = rows[ayahs.length] as List<dynamic>;
        final text = row[0] as String;
        ayahs.add(
          QuranVerse(
            number: ayahs.length + 1,
            text: i == 1 ? _withoutBasmala(number, text) : text,
            numberInSurah: i,
            juz: row[1] as int,
            manzil: row[2] as int,
            page: row[3] as int,
            ruku: row[4] as int,
            hizbQuarter: row[5] as int,
            sajda: row[6] == 1,
          ),
        );
      }
      surahs.add(
        QuranChapter(
          number: number,
          name: surah[0] as String,
          englishName: surah[1] as String,
          englishNameTranslation: surah[2] as String,
          numberOfAyahs: count,
          revelationType: surah[3] as String,
        ),
      );
    }
    return QuranText._(surahs, ayahs, firstIndex);
  }

  static const int pageCount = 604;

  final List<QuranChapter> _surahs;
  final List<QuranVerse> _ayahs;
  final List<int> _firstIndex;

  /// All 114 surahs, without their ayahs.
  List<QuranChapter> get surahs => _surahs;

  int get ayahCount => _ayahs.length;

  /// The source puts the basmala in front of a surah's first ayah. It is not
  /// part of the ayah (except in Al-Fatiha), and the reading pages draw it
  /// above the surah themselves.
  static String _withoutBasmala(int surah, String text) {
    if (!opensWithBasmala(surah)) return text;
    return text.split(' ').skip(4).join(' ');
  }

  /// Whether the basmala is written above [surah] as a line of its own.
  static bool opensWithBasmala(int surah) => surah != 1 && surah != 9;

  QuranChapter surah(int number) => _surahs[number - 1];

  List<QuranVerse> ayahsOf(int surah) {
    final first = _firstIndex[surah - 1];
    return _ayahs.sublist(first, first + this.surah(surah).numberOfAyahs);
  }

  QuranVerse ayah(int surah, int ayah) => _ayahs[indexOf(surah, ayah)];

  /// Position of an ayah in the whole Quran, from 0.
  int indexOf(int surah, int ayah) => _firstIndex[surah - 1] + ayah - 1;

  /// The ayah at [index] in the whole Quran, from 0.
  AyahWithSurah ayahAt(int index) {
    var low = 0;
    var high = _firstIndex.length - 1;
    while (low < high) {
      final mid = (low + high + 1) ~/ 2;
      if (_firstIndex[mid] <= index) {
        low = mid;
      } else {
        high = mid - 1;
      }
    }
    final surah = _surahs[low];
    final verse = _ayahs[index];
    return AyahWithSurah(
      numberInSurah: verse.numberInSurah,
      text: verse.text,
      surahNumber: surah.number,
      surahEnglishName: surah.englishName,
      surahArabicName: surah.name,
    );
  }

  List<AyahWithSurah> where(bool Function(QuranVerse verse) test) => [
    for (var i = 0; i < _ayahs.length; i++)
      if (test(_ayahs[i])) ayahAt(i),
  ];

  /// The ayahs on a mushaf page, split by surah.
  List<({QuranChapter surah, List<QuranVerse> ayahs})> page(int number) {
    final result = <({QuranChapter surah, List<QuranVerse> ayahs})>[];
    for (var i = 0; i < _ayahs.length; i++) {
      final verse = _ayahs[i];
      if (verse.page < number) continue;
      if (verse.page > number) break;
      final surah = this.surah(ayahAt(i).surahNumber);
      if (result.isEmpty || result.last.surah.number != surah.number) {
        result.add((surah: surah, ayahs: []));
      }
      result.last.ayahs.add(verse);
    }
    return result;
  }
}

/// Reads the bundled Quran files, each of them once.
class QuranLocalSource {
  QuranLocalSource._();

  static final QuranLocalSource instance = QuranLocalSource._();

  Future<QuranText>? _text;
  Future<List<String>>? _tajweed;
  Future<List<String>>? _searchTexts;

  Future<QuranText> text() => _text ??= _read('quran.json', _parseText);

  /// Tajweed-tagged text of every ayah, in mushaf order.
  Future<List<String>> tajweed() =>
      _tajweed ??= _read('quran_tajweed.json', _parseStrings);

  /// Modern spelling of every ayah without diacritics, in mushaf order.
  Future<List<String>> searchTexts() =>
      _searchTexts ??= _read('quran_search.json', _parseStrings);

  Future<T> _read<T>(String name, T Function(Uint8List bytes) parse) async {
    final data = await rootBundle.load('assets/data/$name');
    return compute(
      parse,
      data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
    );
  }

  static QuranText _parseText(Uint8List bytes) => QuranText.fromJson(
    jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>,
  );

  static List<String> _parseStrings(Uint8List bytes) =>
      (jsonDecode(utf8.decode(bytes)) as List<dynamic>).cast<String>().toList();
}
