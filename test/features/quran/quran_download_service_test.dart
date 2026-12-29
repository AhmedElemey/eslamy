import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:eslamy/features/quran/service/quran_audio_service.dart';
import 'package:eslamy/features/quran/service/quran_download_service.dart';

void main() {
  late Directory root;

  setUp(() async {
    root = await Directory.systemTemp.createTemp('quran_audio_test');
    QuranDownloadService.rootDirectoryProvider = () async => root;
  });

  tearDown(() async {
    if (await root.exists()) await root.delete(recursive: true);
  });

  Future<File> writeFile(String reciter, String name, int bytes) async {
    final file = File('${root.path}/$reciter/$name');
    await file.parent.create(recursive: true);
    return file.writeAsBytes(List.filled(bytes, 1));
  }

  test('a surah plays from the internet until it is downloaded', () async {
    final remote = await QuranAudioService.getChapterAudioUrl(
      2,
      reciterId: 'Mohammed_Siddiq_Al_Minshawi_Mujawwad',
    );
    expect(
      remote,
      'https://cdn.mp3quran.net/audio/muhammad-minshawi/r2/002.mp3',
    );

    final file = await writeFile(
      'Mohammed_Siddiq_Al_Minshawi_Mujawwad',
      '002.mp3',
      10,
    );
    final local = await QuranAudioService.getChapterAudioUrl(
      2,
      reciterId: 'Mohammed_Siddiq_Al_Minshawi_Mujawwad',
    );
    expect(local, Uri.file(file.path).toString());
    // The downloader itself must still see the remote file.
    expect(
      QuranAudioService.getRemoteChapterAudioUrl(
        2,
        reciterId: 'Mohammed_Siddiq_Al_Minshawi_Mujawwad',
      ),
      remote,
    );
  });

  test('half-finished and empty files are never played', () async {
    await writeFile('Ahmed_Naina', '001.mp3.part', 10);
    await writeFile('Ahmed_Naina', '003.mp3', 0);
    expect(await QuranDownloadService.downloadedFile('Ahmed_Naina', 1), isNull);
    expect(await QuranDownloadService.downloadedFile('Ahmed_Naina', 3), isNull);
  });

  test('lists downloads per reciter with sizes, and deletes them', () async {
    await writeFile('Ahmed_Naina', '114.mp3', 30);
    await writeFile('Ahmed_Naina', '001.mp3', 20);
    await writeFile('Ahmed_Naina', '002.mp3.part', 99);
    await writeFile('Mahmoud_Ali_Al_Banna_Mujawwad', '018.mp3', 5);

    var all = await QuranDownloadService.listDownloads();
    expect(all.map((r) => r.reciterKey), [
      'Ahmed_Naina',
      'Mahmoud_Ali_Al_Banna_Mujawwad',
    ]);
    expect(all.first.surahs, [1, 114]);
    expect(all.first.totalBytes, 50);

    await QuranDownloadService.delete('Ahmed_Naina', 1);
    await QuranDownloadService.deleteReciter('Mahmoud_Ali_Al_Banna_Mujawwad');
    all = await QuranDownloadService.listDownloads();
    expect(all.single.surahs, [114]);
  });

  test('classic reciters are in the picker list', () {
    final keys = QuranAudioService.getAvailableReciters();
    expect(
      keys,
      containsAll([
        'Mohammed_Siddiq_Al_Minshawi_Mujawwad',
        'Mohammed_Siddiq_Al_Minshawi_Muallim',
        'Mahmoud_Khalil_Al_Husary_Mujawwad',
        'Mahmoud_Ali_Al_Banna_Murattal',
        'Mahmoud_Ali_Al_Banna_Mujawwad',
        'Ahmed_Naina',
      ]),
    );
    final ids = QuranAudioService.getAllReciters().map((r) => r['id']);
    expect(ids.toSet().length, ids.length, reason: 'reciter ids are unique');
    expect(
      QuranAudioService.hasPerAyahAudio('Mohammed_Siddiq_Al_Minshawi_Mujawwad'),
      isTrue,
    );
  });

  test('a reciter with some surahs missing skips over them', () {
    const key = 'El_Sayed_Saeed';
    expect(QuranAudioService.surahsOf(key).length, 38);
    expect(QuranAudioService.hasSurah(key, 6), isTrue);
    expect(QuranAudioService.hasSurah(key, 7), isFalse);
    expect(QuranAudioService.nextSurah(key, 6), 12);
    expect(QuranAudioService.previousSurah(key, 12), 6);
    expect(QuranAudioService.nextSurah(key, 108), isNull);
    expect(QuranAudioService.previousSurah(key, 1), isNull);
  });

  test('other reciters have every surah', () {
    expect(QuranAudioService.surahsOf('Hassan_Saleh').length, 114);
    expect(QuranAudioService.isPartial('Hassan_Saleh'), isFalse);
    expect(QuranAudioService.nextSurah('Hassan_Saleh', 113), 114);
    expect(QuranAudioService.nextSurah('Hassan_Saleh', 114), isNull);
    expect(QuranAudioService.surahsOf(null).length, 114);
  });

  test('formatBytes', () {
    expect(formatBytes(512), '512 B');
    expect(formatBytes(1536), '1.5 KB');
    expect(formatBytes(150 * 1024 * 1024), '150 MB');
  });
}
