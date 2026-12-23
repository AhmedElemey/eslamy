import 'package:eslamy/features/quran/data/juz_starting_points.dart';
import 'package:eslamy/features/quran/service/quran_api_service.dart';
import 'package:eslamy/features/quran/service/quran_local_source.dart';
import 'package:eslamy/features/quran/service/quran_search.dart';
import 'package:eslamy/features/quran/service/tajweed_text_parser.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late QuranText text;
  late List<String> tajweed;
  late QuranSearchIndex index;

  setUpAll(() async {
    text = await QuranLocalSource.instance.text();
    tajweed = await QuranLocalSource.instance.tajweed();
    index = QuranSearchIndex(await QuranLocalSource.instance.searchTexts());
  });

  group('bundled text', () {
    test('has every surah, ayah and page', () {
      expect(text.surahs, hasLength(114));
      expect(text.ayahCount, 6236);
      expect(tajweed, hasLength(6236));
      expect(text.surah(2).numberOfAyahs, 286);
      expect(text.ayahsOf(114).last.page, QuranText.pageCount);
      for (var page = 1; page <= QuranText.pageCount; page++) {
        expect(text.page(page), isNotEmpty, reason: 'page $page');
      }
      expect(text.where((v) => v.sajda), hasLength(15));
    });

    test('juz starts agree with the reference points', () {
      for (var i = 0; i < juzStartingPoints.length; i++) {
        final first = text.where((v) => v.juz == i + 1).first;
        expect((first.surahNumber, first.numberInSurah), juzStartingPoints[i]);
      }
    });

    test('takes the basmala out of the first ayah, except in Al-Fatiha', () {
      expect(text.ayah(1, 1).text, startsWith('بِسْمِ'));
      expect(text.ayah(2, 1).text, 'الٓمٓ');
      expect(text.ayah(9, 1).text, startsWith('بَرَ'));
      expect(text.ayah(112, 1).text, startsWith('قُلْ هُوَ'));
      for (final surah in text.surahs) {
        expect(text.ayah(surah.number, 1).text.trim(), isNotEmpty);
      }
    });

    test('a page keeps the surahs on it apart', () {
      final page = text.page(604);
      expect(page.map((p) => p.surah.number), [112, 113, 114]);
      expect(page.first.ayahs, hasLength(4));
    });

    test('ayahAt and indexOf are each other\'s inverse', () {
      for (final (surah, ayah) in [
        (1, 1),
        (1, 7),
        (2, 1),
        (9, 129),
        (114, 6),
      ]) {
        final found = text.ayahAt(text.indexOf(surah, ayah));
        expect((found.surahNumber, found.numberInSurah), (surah, ayah));
      }
    });

    test('no tajweed bracket or tag is ever shown', () {
      for (final raw in tajweed) {
        final shown = parseTajweedText(raw).map((s) => s.text).join();
        expect(shown, isNot(matches(RegExp(r'[\[\]a-z0-9]'))), reason: raw);
      }
    });
  });

  test('QuranApiService reads a surah with a sajda from the bundle', () async {
    final service = QuranApiService();
    final chapter = (await service.getChapter(32)).data;
    expect(chapter.ayahs, hasLength(30));
    expect(chapter.ayahs!.where((a) => a.sajda).single.numberInSurah, 15);
    final tagged = (await service.getChapterTajweed(32)).data;
    expect(tagged.ayahs, hasLength(30));
    expect(tagged.ayahs![1].text, contains('['));
  });

  group('search', () {
    (int, int) at(int i) {
      final ayah = text.ayahAt(i);
      return (ayah.surahNumber, ayah.numberInSurah);
    }

    test('finds words typed without diacritics', () {
      expect(index.search('الله لا اله الا هو الحي القيوم').map(at), [
        (2, 255),
        (3, 2),
      ]);
    });

    test('ignores diacritics and hamza spelling', () {
      expect(index.search('قُلْ هُوَ اللَّهُ أَحَدٌ').map(at), [(112, 1)]);
      expect(
        index.search('يا ايها الناس'),
        index.search('يَا أَيُّهَا النَّاسُ'),
      );
      expect(index.search('ياأيها الناس'), index.search('يا أيها الناس'));
    });

    test('does not count the basmala of every surah', () {
      final found = index.search('بسم الله الرحمن الرحيم').map(at);
      expect(found, [(1, 1), (27, 30)]);
    });

    test('needs Arabic letters', () {
      expect(index.search('a'), isEmpty);
      expect(index.search('mercy'), isEmpty);
      expect(index.search('  '), isEmpty);
    });

    test('reads references in both digit styles', () {
      expect(parseAyahReference('2:255', text), text.indexOf(2, 255));
      expect(parseAyahReference('٢:٢٥٥', text), text.indexOf(2, 255));
      expect(parseAyahReference('2:287', text), isNull);
      expect(parseAyahReference('115:1', text), isNull);
      expect(parseAyahReference('البقرة', text), isNull);
    });
  });
}
