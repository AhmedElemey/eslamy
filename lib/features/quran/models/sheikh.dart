import '../service/quran_audio_service.dart';
import '../service/reciter_avatar_art.dart';
import 'quran_models.dart';

/// One recording by a sheikh, e.g. the murattal or the mujawwad mushaf.
class SheikhRecording {
  const SheikhRecording({required this.reciter, required this.style});

  final Reciter reciter;

  /// Raw style from [QuranAudioService]; see `localizedReciterStyle`.
  final String style;

  String get key => reciter.relativePath;
}

/// A sheikh with all their recordings. [QuranAudioService] lists every
/// recording as a separate reciter, so Al-Minshawi is there three times.
class Sheikh {
  const Sheikh({
    required this.name,
    required this.arabicName,
    required this.recordings,
  });

  final String name;
  final String arabicName;

  /// Never empty.
  final List<SheikhRecording> recordings;

  /// The recording whose photo stands for the sheikh.
  int get avatarId =>
      recordings
          .map((r) => r.reciter.id)
          .where((id) => reciterPhotoAsset(id) != null)
          .firstOrNull ??
      recordings.first.reciter.id;

  bool isFavorite(List<String> favoriteKeys) =>
      recordings.any((r) => favoriteKeys.contains(r.key));
}

/// Groups [reciters] (default: every reciter in the app) by sheikh, in the
/// order they are listed.
List<Sheikh> groupSheikhs([List<Map<String, String>>? reciters]) {
  final groups = <String, List<Map<String, String>>>{};
  for (final r in reciters ?? QuranAudioService.getAllReciters()) {
    groups.putIfAbsent(r['arabicName']!, () => []).add(r);
  }
  return [
    for (final MapEntry(key: arabicName, value: group) in groups.entries)
      Sheikh(
        name: _commonName([for (final r in group) r['englishName']!]),
        arabicName: arabicName,
        recordings: [
          for (final r in group)
            SheikhRecording(
              style: r['style']!,
              reciter: Reciter(
                id: int.parse(r['id']!),
                name: r['englishName']!,
                arabicName: arabicName,
                relativePath: r['key']!,
              ),
            ),
        ],
      ),
  ];
}

/// The words all [names] start with: English names carry the style
/// ("Abdul Basit Mujawwad", "Abdul Basit Murattal").
String _commonName(List<String> names) {
  final words = names.first.split(' ');
  var length = words.length;
  for (final name in names.skip(1)) {
    final other = name.split(' ');
    var i = 0;
    while (i < length && i < other.length && words[i] == other[i]) {
      i++;
    }
    length = i;
  }
  if (length == 0) return names.first;
  return words.take(length).join(' ').replaceFirst(RegExp(r'[\s(\-–—,]+$'), '');
}
