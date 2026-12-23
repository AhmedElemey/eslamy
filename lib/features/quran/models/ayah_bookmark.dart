/// An ayah the user saved to come back to.
class AyahBookmark {
  const AyahBookmark({
    required this.surah,
    required this.ayah,
    required this.savedAt,
  });

  final int surah;
  final int ayah;
  final DateTime savedAt;
}
