import 'quran_models.dart';

/// Where listening last stopped: a point in a whole surah, or an ayah of a
/// selected range.
class ListeningProgress {
  const ListeningProgress({
    required this.chapterNumber,
    required this.reciter,
    this.fraction = 0,
    this.position = Duration.zero,
    this.rangeStart,
    this.rangeEnd,
    this.rangeAyah,
  });

  final int chapterNumber;
  final Reciter reciter;

  /// Share of the surah already heard (0..1).
  final double fraction;
  final Duration position;

  final int? rangeStart;
  final int? rangeEnd;
  final int? rangeAyah;

  bool get isRange =>
      rangeStart != null && rangeEnd != null && rangeAyah != null;

  Map<String, dynamic> toJson() => {
    'chapterNumber': chapterNumber,
    'reciter': reciter.toJson(),
    'fraction': fraction,
    'positionMs': position.inMilliseconds,
    'rangeStart': rangeStart,
    'rangeEnd': rangeEnd,
    'rangeAyah': rangeAyah,
  };

  factory ListeningProgress.fromJson(Map<String, dynamic> json) =>
      ListeningProgress(
        chapterNumber: json['chapterNumber'] as int,
        reciter: Reciter.fromJson(json['reciter'] as Map<String, dynamic>),
        fraction: (json['fraction'] as num).toDouble(),
        position: Duration(milliseconds: json['positionMs'] as int),
        rangeStart: json['rangeStart'] as int?,
        rangeEnd: json['rangeEnd'] as int?,
        rangeAyah: json['rangeAyah'] as int?,
      );
}
