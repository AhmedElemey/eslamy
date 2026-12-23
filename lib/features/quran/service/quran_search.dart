import '../../../core/utils/arabic_search.dart';
import 'quran_local_source.dart';

final _pauseMarks = RegExp('[\u06D6-\u06ED]');
final _notArabic = RegExp('[^\u0621-\u064A ]');
final _reference = RegExp(r'^(\d{1,3})\s*[:/\-]\s*(\d{1,3})$');

String _fold(String text) => text
    .replaceAll(_pauseMarks, ' ')
    .split(' ')
    .map(foldForSearch)
    .where((word) => word.isNotEmpty)
    .join(' ');

/// Finds ayahs by their words, whatever the diacritics or hamza spelling.
class QuranSearchIndex {
  QuranSearchIndex(List<String> texts)
    : _texts = [for (final text in texts) _fold(text)];

  final List<String> _texts;

  static const int minLetters = 2;

  /// Positions (see [QuranText.ayahAt]) of the ayahs containing [query], in
  /// mushaf order.
  List<int> search(String query) {
    final folded = _fold(query).replaceAll(_notArabic, '').trim();
    if (folded.replaceAll(' ', '').length < minLetters) return const [];
    final matches = _matching(folded, (text) => text);
    if (matches.isNotEmpty) return matches;
    // People join or split some words differently (يا أيها / ياأيها).
    return _matching(
      folded.replaceAll(' ', ''),
      (text) => text.replaceAll(' ', ''),
    );
  }

  List<int> _matching(String query, String Function(String) prepare) => [
    for (var i = 0; i < _texts.length; i++)
      if (prepare(_texts[i]).contains(query)) i,
  ];
}

/// Reads "2:255" (or ٢:٢٥٥) as an ayah's position, or null.
int? parseAyahReference(String query, QuranText text) {
  final western = query.trim().replaceAllMapped(
    RegExp('[٠-٩]'),
    (m) => '${m[0]!.codeUnitAt(0) - 0x0660}',
  );
  final match = _reference.firstMatch(western);
  if (match == null) return null;
  final surah = int.parse(match[1]!);
  final ayah = int.parse(match[2]!);
  if (surah < 1 || surah > text.surahs.length) return null;
  if (ayah < 1 || ayah > text.surah(surah).numberOfAyahs) return null;
  return text.indexOf(surah, ayah);
}
