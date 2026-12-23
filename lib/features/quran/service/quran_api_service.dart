import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import '../models/quran_models.dart';
import 'quran_audio_service.dart';
import 'quran_local_source.dart';
import 'quran_text_cache.dart';

class QuranApiService {
  static const String baseUrl = 'https://api.alquran.cloud/v1';
  late final Dio _dio;

  QuranApiService({QuranLocalSource? local, QuranTextCache? cache})
    : _local = local ?? QuranLocalSource.instance,
      _cache = cache ?? const QuranTextCache() {
    _dio = Dio(
      BaseOptions(
        baseUrl: baseUrl,
        connectTimeout: const Duration(seconds: 30),
        receiveTimeout: const Duration(seconds: 30),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      ),
    );
  }

  final QuranLocalSource _local;
  final QuranTextCache _cache;

  /// Get list of all Quran chapters
  Future<List<QuranChapter>> getChapters() async =>
      (await _local.text()).surahs;

  /// Get a specific chapter with all its verses
  Future<QuranChapterResponse> getChapter(int chapterNumber) async {
    final text = await _local.text();
    return _chapterWith(
      text.surah(chapterNumber),
      text.ayahsOf(chapterNumber),
    );
  }

  /// Get a specific verse
  Future<QuranVerseResponse> getVerse(
    int chapterNumber,
    int verseNumber,
  ) async {
    final text = await _local.text();
    return QuranVerseResponse(
      chapter: text.surah(chapterNumber),
      verse: text.ayah(chapterNumber, verseNumber),
    );
  }

  /// Get a chapter with Tajweed-tagged text (bracket format — see
  /// tajweed_text_parser.dart) instead of plain Uthmani text.
  Future<QuranChapterResponse> getChapterTajweed(int chapterNumber) async {
    final text = await _local.text();
    final tajweed = await _local.tajweed();
    return _chapterWith(text.surah(chapterNumber), [
      for (final verse in text.ayahsOf(chapterNumber))
        QuranVerse(
          number: verse.number,
          text: tajweed[verse.number - 1],
          numberInSurah: verse.numberInSurah,
          juz: verse.juz,
          manzil: verse.manzil,
          page: verse.page,
          ruku: verse.ruku,
          hizbQuarter: verse.hizbQuarter,
          sajda: verse.sajda,
        ),
    ]);
  }

  static QuranChapterResponse _chapterWith(
    QuranChapter chapter,
    List<QuranVerse> ayahs,
  ) => QuranChapterResponse(
    data: QuranChapter(
      number: chapter.number,
      name: chapter.name,
      englishName: chapter.englishName,
      englishNameTranslation: chapter.englishNameTranslation,
      numberOfAyahs: chapter.numberOfAyahs,
      revelationType: chapter.revelationType,
      ayahs: ayahs,
    ),
  );

  /// Reads [path] from the cache, or downloads and keeps it.
  Future<Map<String, dynamic>> _getCached(String path) async {
    final cached = await _cache.read(path);
    if (cached is Map<String, dynamic>) return cached;
    final response = await _dio.get(path);
    final data = response.data as Map<String, dynamic>;
    await _cache.write(path, data);
    return data;
  }

  /// Get the tafsir (exegesis) for one specific ayah — ar.jalalayn (Tafsir
  /// Al-Jalalayn) is a real per-ayah tafsir edition, unlike ar.muyassar
  /// (a translation) which this used to call by mistake.
  Future<AyahTafsir> getTafseer(int chapterNumber, int verseNumber) async {
    return getAyahInEdition(chapterNumber, verseNumber, 'ar.jalalayn');
  }

  /// Get one ayah's text in a given edition (a translation, a tafsir, or a
  /// plain recitation edition) — same `/ayah/{s}:{a}/{edition}` shape
  /// [getTafseer] uses, just with the edition identifier parametrized so it
  /// can also serve a single verse's translation text (e.g. for the "ayah
  /// of the day" home widget) without a whole-chapter fetch.
  Future<AyahTafsir> getAyahInEdition(
    int chapterNumber,
    int verseNumber,
    String editionIdentifier,
  ) async {
    try {
      return AyahTafsir.fromJson(
        await _getCached(
          '/ayah/$chapterNumber:$verseNumber/$editionIdentifier',
        ),
      );
    } on DioException catch (e) {
      debugPrint(
        'DioException in getAyahInEdition($chapterNumber:$verseNumber/$editionIdentifier): ${e.toString()}',
      );
      throw _handleError(e);
    } catch (e, st) {
      debugPrint(
        'Failed parsing ayah $chapterNumber:$verseNumber/$editionIdentifier: $e\n$st',
      );
      rethrow;
    }
  }

  /// Get available reciters
  Future<List<Reciter>> getReciters() async {
    try {
      final response = await _dio.get('/edition');
      final List<dynamic> editions = response.data['data'];
      final audioEditions =
          editions.where((edition) => edition['format'] == 'audio').toList();
      return audioEditions.map((edition) => Reciter.fromJson(edition)).toList();
    } on DioException catch (e) {
      debugPrint('DioException in getReciters: ${e.toString()}');
      throw _handleError(e);
    }
  }

  /// Get audio file for a specific verse
  Future<String> getVerseAudio(
    int chapterNumber,
    int verseNumber, {
    String? reciterId,
  }) async {
    try {
      // Use the audio service to get verse audio
      return await QuranAudioService.getVerseAudioUrl(
        chapterNumber,
        verseNumber,
        reciterId: reciterId,
      );
    } on DioException catch (e) {
      debugPrint('DioException in getVerseAudio: ${e.toString()}');
      throw _handleError(e);
    }
  }

  /// Get the list of selectable translation editions (100+ languages).
  Future<List<TranslationEdition>> getTranslationEditions() async {
    try {
      final data = await _getCached('/edition?format=text&type=translation');
      final List<dynamic> editions = data['data'];
      return editions
          .map((e) => TranslationEdition.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      debugPrint('DioException in getTranslationEditions: ${e.toString()}');
      throw _handleError(e);
    }
  }

  /// Get a full chapter in the given translation edition (any identifier
  /// from getTranslationEditions, e.g. 'en.sahih', 'fr.hamidullah').
  Future<QuranChapterResponse> getChapterTranslation(
    int chapterNumber, {
    String editionIdentifier = 'en.sahih',
  }) async {
    try {
      final data = await _getCached('/surah/$chapterNumber/$editionIdentifier');
      return _parseChapterResponse(
        data,
        context: 'getChapterTranslation($chapterNumber, $editionIdentifier)',
      );
    } on DioException catch (e) {
      debugPrint('DioException in getChapterTranslation: ${e.toString()}');
      throw _handleError(e);
    }
  }

  /// Get all ayahs in a Juz (Para), 1-30 — spans surah boundaries.
  Future<List<AyahWithSurah>> getJuz(int juzNumber) async =>
      (await _local.text()).where((verse) => verse.juz == juzNumber);

  /// Get all ayahs on a mushaf page, 1-604 — spans surah boundaries.
  Future<List<AyahWithSurah>> getPage(int pageNumber) async =>
      (await _local.text()).where((verse) => verse.page == pageNumber);

  /// Get all ayahs in a Hizb quarter, 1-240 (quarters are numbered directly
  /// rather than Hizb-then-quarter).
  Future<List<AyahWithSurah>> getHizbQuarter(int quarterNumber) async =>
      (await _local.text()).where((v) => v.hizbQuarter == quarterNumber);

  QuranChapterResponse _parseChapterResponse(
    dynamic payload, {
    required String context,
  }) {
    try {
      if (payload is! Map<String, dynamic>) {
        throw FormatException('$context: expected JSON object');
      }
      final parsed = QuranChapterResponse.fromJson(payload);
      final expected = parsed.data.numberOfAyahs;
      final actual = parsed.data.ayahs?.length;
      if (actual != null && actual != expected) {
        debugPrint('$context: ayah count $actual != numberOfAyahs $expected');
      }
      return parsed;
    } catch (e, st) {
      _logFailedAyahs(payload, context: context);
      debugPrint('$context: chapter parse failed: $e\n$st');
      rethrow;
    }
  }

  void _logFailedAyahs(dynamic payload, {required String context}) {
    final data = (payload is Map) ? payload['data'] : null;
    final ayahs = (data is Map) ? data['ayahs'] : null;
    if (ayahs is! List) return;
    for (var i = 0; i < ayahs.length; i++) {
      final raw = ayahs[i];
      try {
        QuranVerse.fromJson(raw as Map<String, dynamic>);
      } catch (ayahError) {
        final numberInSurah = (raw is Map) ? raw['numberInSurah'] : null;
        debugPrint(
          '$context: ayah[$i] numberInSurah=$numberInSurah failed: $ayahError',
        );
      }
    }
  }

  Exception _handleError(DioException e) {
    debugPrint('Error details: ${e.toString()}');
    debugPrint('Error type: ${e.type}');
    debugPrint('Error message: ${e.message}');
    debugPrint('Response status: ${e.response?.statusCode}');
    debugPrint('Response data: ${e.response?.data}');
    debugPrint('Request URL: ${e.requestOptions.uri}');

    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return Exception(
          'Connection timeout. Please check your internet connection.',
        );
      case DioExceptionType.badResponse:
        final statusCode = e.response?.statusCode;
        if (statusCode == 404) {
          return Exception('Requested resource not found.');
        } else if (statusCode == 500) {
          return Exception('Server error. Please try again later.');
        }
        return Exception('Request failed with status: $statusCode');
      case DioExceptionType.cancel:
        return Exception('Request was cancelled.');
      case DioExceptionType.connectionError:
        return Exception('No internet connection. Please check your network.');
      default:
        return Exception('An unexpected error occurred: ${e.message}');
    }
  }
}
