import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../android_app_id.dart';

/// The callers to choose from. Only the first comes with the app; the others
/// are downloaded when chosen (see adhan_downloads.dart), from the recordings
/// at https://aladhan.com/download-adhans.
///
/// The enum names are stored in the settings, so don't rename them.
enum AdhanVoice {
  alafasy('Mishary Alafasy', 'مشاري العفاسي'),
  alafasy2(
    'Mishary Alafasy (2)',
    'مشاري العفاسي (٢)',
    remoteFile: 'a4.mp3',
    takbeerEnd: 582821,
  ),
  alafasy3(
    'Mishary Alafasy (3)',
    'مشاري العفاسي (٣)',
    remoteFile: 'a7.mp3',
    takbeerStart: 75500,
    takbeerEnd: 352653,
  ),
  nafees(
    'Ahmad al-Nafees',
    'أحمد النفيس',
    remoteFile: 'a1.mp3',
    takbeerStart: 142400,
    takbeerEnd: 433037,
  ),
  zahrani(
    'Mansour al-Zahrani',
    'منصور الزهراني',
    remoteFile: 'a11-mansour-al-zahrani.mp3',
    takbeerEnd: 665300,
  ),
  ozcan(
    'Hafiz Mustafa Özcan',
    'حافظ مصطفى أوزجان',
    remoteFile: 'a2.mp3',
    takbeerEnd: 344430,
  );

  const AdhanVoice(
    this.englishName,
    this.arabicName, {
    this.remoteFile,
    this.takbeerStart = 0,
    this.takbeerEnd = 0,
  });

  final String englishName;
  final String arabicName;

  /// Null for the voice that comes with the app.
  final String? remoteFile;

  /// The bytes of the downloaded file that hold the opening takbeer: from the
  /// end of any silence before it to the pause after it.
  final int takbeerStart, takbeerEnd;

  bool get isBundled => remoteFile == null;

  String? get url =>
      isBundled ? null : 'https://cdn.aladhan.com/audio/adhans/$remoteFile';

  String displayName(String languageCode) =>
      languageCode == 'ar' ? arabicName : englishName;
}

/// How much of the adhan is played.
enum AdhanLength {
  full,

  /// Only the opening takbeer.
  takbeer,
}

/// What an adhan alert plays: whose voice, and how much of it.
class AdhanSound {
  const AdhanSound({
    this.voice = AdhanVoice.alafasy,
    this.length = AdhanLength.full,
  });

  final AdhanVoice voice;
  final AdhanLength length;

  static final List<AdhanSound> all = [
    for (final voice in AdhanVoice.values)
      for (final length in AdhanLength.values)
        AdhanSound(voice: voice, length: length),
  ];

  /// Name of a bundled voice's recording in android/app/src/main/res/raw.
  String get androidResource => switch (length) {
    AdhanLength.full => 'adhan_full',
    AdhanLength.takbeer => 'adhan_alafasy_takbeer',
  };

  /// Name of a downloaded voice's recording.
  String get fileName => switch (length) {
    AdhanLength.full => '${voice.name}.mp3',
    AdhanLength.takbeer => '${voice.name}_takbeer.mp3',
  };

  AndroidNotificationSound get androidSound =>
      voice.isBundled
          ? RawResourceAndroidNotificationSound(androidResource)
          // Served by AdhanSoundProvider.kt.
          : UriAndroidNotificationSound(
            'content://$androidAppId.adhan/$fileName',
          );

  /// Android ties the sound to the channel, so each sound has its own. The
  /// first one keeps the id it had when it was the only adhan, and with it
  /// whatever the user changed about it in the system settings.
  String get channelId =>
      this == const AdhanSound()
          ? 'adhan_calls_v3'
          : 'adhan_${voice.name}_${length.name}_v1';

  AdhanSound copyWith({AdhanVoice? voice, AdhanLength? length}) =>
      AdhanSound(voice: voice ?? this.voice, length: length ?? this.length);

  /// Storage form, e.g. `alafasy:takbeer`.
  String encode() => '${voice.name}:${length.name}';

  /// Null if [stored] is missing or names something this version lacks.
  static AdhanSound? tryDecode(String? stored) {
    final parts = (stored ?? '').split(':');
    if (parts.length != 2) return null;
    final voice = AdhanVoice.values.asNameMap()[parts[0]];
    final length = AdhanLength.values.asNameMap()[parts[1]];
    if (voice == null || length == null) return null;
    return AdhanSound(voice: voice, length: length);
  }

  @override
  bool operator ==(Object other) =>
      other is AdhanSound && other.voice == voice && other.length == length;

  @override
  int get hashCode => Object.hash(voice, length);
}
