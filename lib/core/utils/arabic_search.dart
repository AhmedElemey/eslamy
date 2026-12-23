final _diacritics = RegExp('[\u0610-\u061A\u064B-\u065F\u0670\u0640]');
final _spaces = RegExp(r'\s+');

/// Folds the spellings people type interchangeably (أحمد / احمد, عبد الله /
/// عبدالله, مصطفى / مصطفي, diacritics, Latin case) so a search matches
/// whichever one the data uses. For comparison only, never for display.
String foldForSearch(String text) {
  return text
      .toLowerCase()
      .replaceAll(_diacritics, '')
      .replaceAll(RegExp('[أإآٱ]'), 'ا')
      .replaceAll('ى', 'ي')
      .replaceAll('ئ', 'ي')
      .replaceAll('ؤ', 'و')
      .replaceAll('ة', 'ه')
      .replaceAll(_spaces, '');
}
