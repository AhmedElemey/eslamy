import 'quran_download_service.dart';

/// Thrown when asked to play a surah the chosen reciter has no recording of.
class SurahNotRecordedException implements Exception {
  const SurahNotRecordedException(this.surah, this.reciterKey);

  final int surah;
  final String reciterKey;

  @override
  String toString() => 'No recording of surah $surah by $reciterKey';
}

class QuranAudioService {
  // Available reciters with enhanced data. `server` is the verified-working
  // base URL from mp3quran.net's official API (mp3quran.net/api/v3/reciters) —
  // each file is `${server}{surahNumber, zero-padded to 3 digits}.mp3`.
  static const Map<String, Map<String, String>> _reciters = {
    'Abdul_Basit_Mujawwad': {
      'id': '1',
      'englishName': 'Abdul Basit Mujawwad',
      'arabicName': 'عبد الباسط عبد الصمد',
      'style': 'Mujawwad (Melodic)',
      'server': 'https://server7.mp3quran.net/basit/Almusshaf-Al-Mojawwad/',
    },
    'Abdul_Basit_Murattal': {
      'id': '2',
      'englishName': 'Abdul Basit Murattal',
      'arabicName': 'عبد الباسط عبد الصمد',
      'style': 'Murattal (Slow)',
      'server': 'https://server7.mp3quran.net/basit/',
    },
    'Mishary_Rashid_Alafasy': {
      'id': '3',
      'englishName': 'Mishary Rashid Alafasy',
      'arabicName': 'مشاري راشد العفاسي',
      'style': 'Modern',
      'server': 'https://server8.mp3quran.net/afs/',
    },
    'Saad_Al_Ghamdi': {
      'id': '4',
      'englishName': 'Saad Al Ghamdi',
      'arabicName': 'سعد الغامدي',
      'style': 'Traditional',
      'server': 'https://server7.mp3quran.net/s_gmd/',
    },
    'Saud_Al_Shuraim': {
      'id': '5',
      'englishName': 'Saud Al Shuraim',
      'arabicName': 'سعود الشريم',
      'style': 'Traditional',
      'server': 'https://server7.mp3quran.net/shur/',
    },
    'Abdullah_Matroud': {
      'id': '6',
      'englishName': 'Abdullah Matroud',
      'arabicName': 'عبد الله المطرود',
      'style': 'Murattal',
      'server': 'https://server8.mp3quran.net/mtrod/',
    },
    'Muhammad_Ayyub': {
      'id': '7',
      'englishName': 'Muhammad Ayyub',
      'arabicName': 'محمد أيوب',
      'style': 'Traditional',
      'server': 'https://server8.mp3quran.net/ayyub/',
    },
    'Yasser_Al_Dosari': {
      'id': '8',
      'englishName': 'Yasser Al Dosari',
      'arabicName': 'ياسر الدوسري',
      'style': 'Modern',
      'server': 'https://server11.mp3quran.net/yasser/',
    },
    'Maher_Al_Muaiqly': {
      'id': '9',
      'englishName': 'Maher Al Muaiqly',
      'arabicName': 'ماهر المعيقلي',
      'style': 'Traditional',
      'server': 'https://server12.mp3quran.net/maher/',
    },
    'Muhammad_Al_Muhaisany': {
      'id': '10',
      'englishName': 'Muhammad Al Muhaisany',
      'arabicName': 'محمد المحيسني',
      'style': 'Modern',
      'server': 'https://server11.mp3quran.net/mhsny/',
    },
    'Abdulrahman_Al_Sudais': {
      'id': '11',
      'englishName': 'Abdul Rahman Al Sudais',
      'arabicName': 'عبد الرحمن السديس',
      'style': 'Traditional',
      'server': 'https://server11.mp3quran.net/sds/',
    },
    'Mahmoud_Khalil_Al_Husary': {
      'id': '12',
      'englishName': 'Mahmoud Khalil Al Husary',
      'arabicName': 'محمود خليل الحصري',
      'style': 'Murattal',
      'server': 'https://server13.mp3quran.net/husr/',
    },
    'Mohammed_Siddiq_Al_Minshawi': {
      'id': '13',
      'englishName': 'Mohammed Siddiq Al Minshawi',
      'arabicName': 'محمد صديق المنشاوي',
      'style': 'Murattal',
      'server': 'https://server10.mp3quran.net/minsh/',
    },
    'Ahmad_Al_Ajmy': {
      'id': '14',
      'englishName': 'Ahmad Al Ajmy',
      'arabicName': 'أحمد بن علي العجمي',
      'style': 'Traditional',
      'server': 'https://server10.mp3quran.net/ajm/',
    },
    'Hani_Ar_Rifai': {
      'id': '15',
      'englishName': 'Hani Ar Rifai',
      'arabicName': 'هاني الرفاعي',
      'style': 'Traditional',
      'server': 'https://server8.mp3quran.net/hani/',
    },
    'Nasser_Al_Qatami': {
      'id': '16',
      'englishName': 'Nasser Al Qatami',
      'arabicName': 'ناصر القطامي',
      'style': 'Modern',
      'server': 'https://server6.mp3quran.net/qtm/',
    },
    'Fares_Abbad': {
      'id': '17',
      'englishName': 'Fares Abbad',
      'arabicName': 'فارس عباد',
      'style': 'Modern',
      'server': 'https://server8.mp3quran.net/frs_a/',
    },
    'Salah_Bukhatir': {
      'id': '18',
      'englishName': 'Salah Bukhatir',
      'arabicName': 'صلاح بو خاطر',
      'style': 'Traditional',
      'server': 'https://server8.mp3quran.net/bu_khtr/',
    },
    'Muhammad_Jibreel': {
      'id': '19',
      'englishName': 'Muhammad Jibreel',
      'arabicName': 'محمد جبريل',
      'style': 'Traditional',
      'server': 'https://server8.mp3quran.net/jbrl/',
    },
    'Abu_Bakr_Al_Shatri': {
      'id': '20',
      'englishName': 'Abu Bakr Al Shatri',
      'arabicName': 'أبو بكر الشاطري',
      'style': 'Modern',
      'server': 'https://server11.mp3quran.net/shatri/',
    },
    'Muhammad_Al_Lohaidan': {
      'id': '21',
      'englishName': 'Muhammad Al Lohaidan',
      'arabicName': 'محمد اللحيدان',
      'style': 'Traditional',
      'server': 'https://server8.mp3quran.net/lhdan/',
    },
    'Abdulmohsen_Al_Qasim': {
      'id': '22',
      'englishName': 'Abdulmohsen Al Qasim',
      'arabicName': 'عبدالمحسن القاسم',
      'style': 'Traditional',
      'server': 'https://server8.mp3quran.net/qasm/',
    },
    'Ali_Jaber': {
      'id': '23',
      'englishName': 'Ali Jaber',
      'arabicName': 'علي جابر',
      'style': 'Traditional',
      'server': 'https://server11.mp3quran.net/a_jbr/',
    },
    'Mustafa_Ismail': {
      'id': '24',
      'englishName': 'Mustafa Ismail',
      'arabicName': 'مصطفى إسماعيل',
      'style': 'Mujawwad (Melodic)',
      'server': 'https://server8.mp3quran.net/mustafa/',
    },
    'Ali_Al_Hudhaify': {
      'id': '25',
      'englishName': 'Ali Al Hudhaify',
      'arabicName': 'علي بن عبدالرحمن الحذيفي',
      'style': 'Traditional',
      'server': 'https://server9.mp3quran.net/hthfi/',
    },
    'Muhammad_Al_Tablawy': {
      'id': '26',
      'englishName': 'Muhammad Al Tablawy',
      'arabicName': 'محمد الطبلاوي',
      'style': 'Mujawwad (Melodic)',
      'server': 'https://server12.mp3quran.net/tblawi/',
    },
    'Abdullah_Basfer': {
      'id': '27',
      'englishName': 'Abdullah Basfer',
      'arabicName': 'عبدالله بصفر',
      'style': 'Traditional',
      'server': 'https://server6.mp3quran.net/bsfr/',
    },
    'Bandar_Balilah': {
      'id': '28',
      'englishName': 'Bandar Balilah',
      'arabicName': 'بندر بليلة',
      'style': 'Modern',
      'server': 'https://server6.mp3quran.net/balilah/',
    },
    'Salah_Albudair': {
      'id': '29',
      'englishName': 'Salah Al Budair',
      'arabicName': 'صلاح البدير',
      'style': 'Traditional',
      'server': 'https://server6.mp3quran.net/s_bud/',
    },
    'Khalid_Al_Qahtani': {
      'id': '30',
      'englishName': 'Khalid Al Qahtani',
      'arabicName': 'خالد القحطاني',
      'style': 'Modern',
      'server': 'https://server10.mp3quran.net/qht/',
    },
    'Khalifa_Al_Tunaiji': {
      'id': '31',
      'englishName': 'Khalifa Al Tunaiji',
      'arabicName': 'خليفة الطنيجي',
      'style': 'Traditional',
      'server': 'https://server12.mp3quran.net/tnjy/',
    },
    'Wadee_Al_Yamani': {
      'id': '32',
      'englishName': 'Wadee Al Yamani',
      'arabicName': 'وديع اليمني',
      'style': 'Modern',
      'server': 'https://server6.mp3quran.net/wdee3/',
    },
    // Classic Egyptian reciters' heritage recordings (mp3quran.net API v3,
    // Hafs 'an 'Asim, all 114 surahs each).
    'Mohammed_Siddiq_Al_Minshawi_Mujawwad': {
      'id': '33',
      'englishName': 'Mohammed Siddiq Al Minshawi',
      'arabicName': 'محمد صديق المنشاوي',
      'style': 'Mujawwad (Melodic)',
      'server': 'https://cdn.mp3quran.net/audio/muhammad-minshawi/r2/',
    },
    'Mohammed_Siddiq_Al_Minshawi_Muallim': {
      'id': '34',
      'englishName': 'Mohammed Siddiq Al Minshawi',
      'arabicName': 'محمد صديق المنشاوي',
      'style': 'Muallim (Teaching)',
      'server': 'https://cdn.mp3quran.net/audio/muhammad-minshawi/r3/',
    },
    'Mahmoud_Khalil_Al_Husary_Mujawwad': {
      'id': '35',
      'englishName': 'Mahmoud Khalil Al Husary',
      'arabicName': 'محمود خليل الحصري',
      'style': 'Mujawwad (Melodic)',
      'server': 'https://cdn.mp3quran.net/audio/mahmoud-husary/r2/',
    },
    'Mahmoud_Ali_Al_Banna_Murattal': {
      'id': '36',
      'englishName': 'Mahmoud Ali Al Banna',
      'arabicName': 'محمود علي البنا',
      'style': 'Murattal',
      'server': 'https://cdn.mp3quran.net/audio/mahmoud-banna/r1/',
    },
    'Mahmoud_Ali_Al_Banna_Mujawwad': {
      'id': '37',
      'englishName': 'Mahmoud Ali Al Banna',
      'arabicName': 'محمود علي البنا',
      'style': 'Mujawwad (Melodic)',
      'server': 'https://cdn.mp3quran.net/audio/mahmoud-banna/r2/',
    },
    'Ahmed_Naina': {
      'id': '38',
      'englishName': 'Ahmed Naina',
      'arabicName': 'أحمد نعينع',
      'style': 'Murattal',
      'server': 'https://cdn.mp3quran.net/audio/ahmad-naina/r1/',
    },
    // Not on mp3quran.net: hosted on the Internet Archive, same file naming.
    'El_Sayed_Saeed': {
      'id': '39',
      'englishName': 'El Sayed Saeed',
      'arabicName': 'السيد سعيد',
      'style': 'Mujawwad (Melodic)',
      'server': 'https://archive.org/download/019_20221105/',
    },
    'Hassan_Saleh': {
      'id': '40',
      'englishName': 'Hassan Saleh',
      'arabicName': 'حسن صالح',
      'style': 'Murattal',
      'server':
          'https://archive.org/download/qqqqqqqqqqqqqqqdwsiy1433_gmail_002_201904/',
    },
  };

  /// The surahs on offer from reciters who never recorded all 114. Reciters
  /// not listed here have every surah.
  static const Map<String, List<int>> _partialReciters = {
    // Recordings of public recitals; some cover only part of the surah.
    'El_Sayed_Saeed': [
      1, 2, 3, 4, 5, 6, 12, 14, 17, 18, 19, 20, 23, 25, 30, 32, 33, 35, 36, //
      39, 49, 50, 55, 59, 66, 69, 73, 85, 86, 87, 89, 90, 91, 92, 93, 97, 99,
      108,
    ],
  };

  static final List<int> _allSurahs = List.unmodifiable([
    for (var surah = 1; surah <= 114; surah++) surah,
  ]);

  /// The surahs [reciterKey] has a recording of, ascending.
  static List<int> surahsOf(String? reciterKey) =>
      _partialReciters[reciterKey] ?? _allSurahs;

  static bool hasSurah(String? reciterKey, int surah) =>
      surahsOf(reciterKey).contains(surah);

  /// Whether [reciterKey] is missing some surahs.
  static bool isPartial(String? reciterKey) =>
      _partialReciters.containsKey(reciterKey);

  /// The closest recorded surah after [surah], or null at the end.
  static int? nextSurah(String? reciterKey, int surah) {
    for (final s in surahsOf(reciterKey)) {
      if (s > surah) return s;
    }
    return null;
  }

  /// The closest recorded surah before [surah], or null at the start.
  static int? previousSurah(String? reciterKey, int surah) {
    for (final s in surahsOf(reciterKey).reversed) {
      if (s < surah) return s;
    }
    return null;
  }

  // everyayah.com folder for each reciter that has true per-ayah files
  // (verified against its directory listing and a live file fetch), used so
  // "play/loop this verse" actually plays that one verse instead of the
  // whole surah. Reciters not listed here have no per-ayah source and fall
  // back to the whole-surah file, same as before.
  static const Map<String, String> _everyayahFolders = {
    'Abdul_Basit_Mujawwad': 'Abdul_Basit_Mujawwad_128kbps',
    'Abdul_Basit_Murattal': 'Abdul_Basit_Murattal_192kbps',
    'Mishary_Rashid_Alafasy': 'Alafasy_128kbps',
    'Saad_Al_Ghamdi': 'Ghamadi_40kbps',
    'Saud_Al_Shuraim': 'Saood_ash-Shuraym_128kbps',
    'Abdullah_Matroud': 'Abdullah_Matroud_128kbps',
    'Muhammad_Ayyub': 'Muhammad_Ayyoub_128kbps',
    'Yasser_Al_Dosari': 'Yasser_Ad-Dussary_128kbps',
    'Maher_Al_Muaiqly': 'MaherAlMuaiqly128kbps',
    // Muhammad_Al_Muhaisany has no everyayah.com per-ayah folder.
    'Mahmoud_Khalil_Al_Husary': 'Husary_128kbps',
    'Mohammed_Siddiq_Al_Minshawi': 'Minshawy_Murattal_128kbps',
    'Mohammed_Siddiq_Al_Minshawi_Mujawwad': 'Minshawy_Mujawwad_192kbps',
    'Mohammed_Siddiq_Al_Minshawi_Muallim': 'Minshawy_Teacher_128kbps',
    'Mahmoud_Khalil_Al_Husary_Mujawwad': 'Husary_128kbps_Mujawwad',
    'Mahmoud_Ali_Al_Banna_Murattal': 'mahmoud_ali_al_banna_32kbps',
    'Ahmed_Naina': 'Ahmed_Neana_128kbps',
  };

  static Future<String> getVerseAudioUrl(
    int chapterNumber,
    int verseNumber, {
    String? reciterId,
  }) async {
    final reciterKey = reciterId ?? 'Abdul_Basit_Mujawwad';
    final folder = _everyayahFolders[reciterKey];
    if (folder == null) {
      // No per-ayah source for this reciter — same whole-surah fallback as
      // before.
      return getChapterAudioUrl(chapterNumber, reciterId: reciterId);
    }
    final surah = chapterNumber.toString().padLeft(3, '0');
    final ayah = verseNumber.toString().padLeft(3, '0');
    return 'https://everyayah.com/data/$folder/$surah$ayah.mp3';
  }

  /// Whether [reciterId] has true per-ayah recordings (everyayah.com), i.e.
  /// whether playing an ayah range actually steps through individual verse
  /// files rather than falling back to the whole-surah file for every step.
  static bool hasPerAyahAudio(String? reciterId) {
    return _everyayahFolders.containsKey(reciterId ?? 'Abdul_Basit_Mujawwad');
  }

  static List<String> getAvailableReciters() {
    return _reciters.keys.toList();
  }

  static Map<String, String> getReciterInfo(String reciterKey) {
    return _reciters[reciterKey] ?? _reciters.values.first;
  }

  static List<Map<String, String>> getAllReciters() {
    return _reciters.entries
        .map((entry) => {'key': entry.key, ...entry.value})
        .toList();
  }

  /// The streaming URL of [chapterNumber]'s whole-surah file for
  /// [reciterId] — always the remote file, never a local download (used by
  /// the downloader itself).
  static String getRemoteChapterAudioUrl(
    int chapterNumber, {
    String? reciterId,
  }) {
    final reciterKey = reciterId ?? 'Abdul_Basit_Mujawwad';
    final server =
        _reciters[reciterKey]?['server'] ??
        _reciters['Abdul_Basit_Murattal']!['server']!;
    final formattedChapterNumber = chapterNumber.toString().padLeft(3, '0');
    return '$server$formattedChapterNumber.mp3';
  }

  /// The URL to play [chapterNumber] from: a `file://` URI when the surah
  /// was downloaded for offline listening, otherwise the streaming URL.
  static Future<String> getChapterAudioUrl(
    int chapterNumber, {
    String? reciterId,
  }) async {
    final reciterKey = reciterId ?? 'Abdul_Basit_Mujawwad';
    final local = await QuranDownloadService.downloadedFile(
      reciterKey,
      chapterNumber,
    );
    if (local != null) return Uri.file(local.path).toString();
    return getRemoteChapterAudioUrl(chapterNumber, reciterId: reciterKey);
  }
}
