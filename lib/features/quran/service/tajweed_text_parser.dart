import '../data/tajweed_rules.dart';

/// A run of verse text with an optional Tajweed rule applied to it.
class TajweedSegment {
  final String text;
  final TajweedRule? rule;

  const TajweedSegment(this.text, [this.rule]);
}

/// Opens a rule span, e.g. `[h:1[` or `[l[` — group 1 is the rule code. The
/// `:<digits>` id is a reference in the source data, not needed to render.
final RegExp _tagStart = RegExp(r'\[([a-z]):?\d*\[');

/// Parses Al Quran Cloud's `quran-tajweed` bracket format into plain-text
/// and rule-tagged segments, e.g. `بِسْمِ [h:1[ٱ]للَّهِ` becomes
/// `[("بِسْمِ ", null), ("ٱ", Hamzat ul Wasl), ("للَّهِ", null)]`.
///
/// A few ayahs put one span inside another (`[o[ُوٓ[s[اْ]]`); the inner rule
/// then applies to its own letters. Brackets themselves are never shown.
List<TajweedSegment> parseTajweedText(String raw) {
  final segments = <TajweedSegment>[];
  // Rule codes of the open spans; null for a bare `[`.
  final open = <String?>[];
  final buffer = StringBuffer();

  void flush() {
    if (buffer.isEmpty) return;
    String? code;
    for (final c in open) {
      code = c ?? code;
    }
    segments.add(TajweedSegment(buffer.toString(), tajweedRules[code]));
    buffer.clear();
  }

  var i = 0;
  while (i < raw.length) {
    final char = raw[i];
    if (char == '[') {
      flush();
      final tag = _tagStart.matchAsPrefix(raw, i);
      open.add(tag?.group(1));
      i = tag?.end ?? i + 1;
    } else if (char == ']') {
      flush();
      if (open.isNotEmpty) open.removeLast();
      i++;
    } else {
      buffer.write(char);
      i++;
    }
  }
  flush();
  return segments;
}
