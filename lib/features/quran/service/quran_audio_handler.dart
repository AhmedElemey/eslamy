import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';

import '../data/surah_names.dart';
import '../models/listening_progress.dart';
import '../models/quran_models.dart';
import 'player_preferences_service.dart';
import 'quran_audio_service.dart';
import 'reciter_avatar_art.dart';

const int kFirstSurahNumber = 1;
const int kLastSurahNumber = 114;

// `_player.setUrl()` is a real network fetch with no built-in timeout of its
// own — if it stalls (e.g. a momentary connectivity drop), it can hang
// indefinitely. Since it runs inside `_runExclusive`'s critical section, a
// stall that never resolves or throws would hold that lock forever and
// permanently block every future play/skip request, not just the current
// one. Capping it here guarantees the lock is always eventually released.
const Duration _kAudioLoadTimeout = Duration(seconds: 15);

const List<double> kPlaybackSpeeds = [0.75, 1, 1.25, 1.5];

/// When playback should pause by itself.
class SleepTimer {
  const SleepTimer.at(DateTime this.endsAt);
  const SleepTimer.endOfTrack() : endsAt = null;

  /// Null means at the end of the current surah or ayah range.
  final DateTime? endsAt;
}

enum _PlayIntent { none, surah, range }

/// True when a finished pass through the current ayah range should start
/// over. A null [repeatTarget] repeats until the user stops; `1` plays once.
bool shouldReplayRange({
  required int? repeatTarget,
  required int completedPlays,
}) {
  return repeatTarget == null || completedPlays + 1 < repeatTarget;
}

/// How many more times a range starts over after the pass now playing. Null
/// repeats until the user stops.
int? rangeRepeatsLeft({
  required int? repeatTarget,
  required int completedPlays,
}) {
  if (repeatTarget == null) return null;
  final left = repeatTarget - completedPlays - 1;
  return left < 0 ? 0 : left;
}

/// Loop mode for an ayah range while [completedPlays] passes are done.
/// Looping natively (instead of seeking back once the range completes) lets
/// the player queue the next pass before this one ends, so a repeat doesn't
/// wait on a fresh network load of the ayah. The last pass runs with
/// [LoopMode.off] so the range completes and pauses.
LoopMode rangeLoopModeFor({
  required int ayahCount,
  required int? repeatTarget,
  required int completedPlays,
}) {
  if (ayahCount <= 0 ||
      !shouldReplayRange(
        repeatTarget: repeatTarget,
        completedPlays: completedPlays,
      )) {
    return LoopMode.off;
  }
  return ayahCount == 1 ? LoopMode.one : LoopMode.all;
}

/// The share of a surah (0..1) to resume from after switching reciters. Zero
/// near the start, where starting over is what the listener expects.
double resumeFractionFor({
  required Duration position,
  required Duration? duration,
}) {
  if (duration == null || duration <= Duration.zero) return 0;
  if (position < const Duration(seconds: 5)) return 0;
  return (position.inMilliseconds / duration.inMilliseconds).clamp(0.0, 0.98);
}

/// Whether an auto-advance from [previousIndex] to [index] wrapped from the
/// last ayah of the range back to the first, i.e. one pass just finished.
/// just_audio reports a load cancelled by the next play/skip as
/// [PlayerInterruptedException], whose text is "Connection aborted". That is
/// a superseded request, not a broken screen.
bool isRecoverablePlaybackError(Object error) {
  return error is PlayerInterruptedException ||
      error.toString() == 'Connection aborted';
}

bool isRangePassWrap({
  required int? previousIndex,
  required int? index,
  required int ayahCount,
}) {
  return ayahCount > 0 && previousIndex == ayahCount - 1 && index == 0;
}

/// Counts finished passes of a looping ayah range from two independent
/// signals — just_audio's auto-advance discontinuity and the sampled playback
/// position — so a loop that one of them misses still gets counted and a
/// finite repeat target can't over-repeat. A pass can be counted only after
/// playback has reached the second half of the range's last ayah, so the
/// same wrap reported by both signals counts once.
class RangePassTracker {
  bool _armed = false;
  Duration _lastPosition = Duration.zero;

  /// Forgets any progress through the current pass — after a new load, a
  /// seek, or the range finishing.
  void reset([Duration position = Duration.zero]) {
    _armed = false;
    _lastPosition = position;
  }

  /// Feeds a sampled playback position. Returns true when the position shows
  /// a single-ayah loop jumping back to its start that hasn't been counted.
  bool onPosition({
    required Duration position,
    required Duration? duration,
    required bool onLastAyah,
    required bool singleAyah,
  }) {
    final previous = _lastPosition;
    _lastPosition = position;
    if (duration == null || duration <= Duration.zero) return false;
    final half = duration * 0.5;
    if (singleAyah && previous >= half && position <= duration * 0.25) {
      return onWrap();
    }
    if (onLastAyah && position >= half) _armed = true;
    return false;
  }

  /// A loop back to the first ayah was reported. Returns true if it finishes
  /// a pass that hasn't been counted yet.
  bool onWrap() {
    if (!_armed) return false;
    _armed = false;
    return true;
  }
}

/// Single app-wide audio session for surah playback. Replaces the old
/// per-screen `AudioPlayer` instances so play state (and the audio itself)
/// survives navigation, and so the OS notification/lock-screen/Control
/// Center controls and the in-app FAB all reflect the same source of truth.
class QuranAudioHandler extends BaseAudioHandler with SeekHandler {
  QuranAudioHandler() {
    _player.playbackEventStream.listen(
      _broadcastState,
      onError: (Object error, StackTrace _) {
        // A source error (bad URL, a load cancelled by the next request)
        // is delivered on this stream. With no onError, Dart treats it as
        // uncaught and the zone handler takes down the whole app — which
        // showed up after a few ayah-to-ayah loads.
        debugPrint('Quran playback event error: $error');
      },
    );
    _player.currentIndexStream.listen(
      _onRangeIndexChanged,
      onError: (Object error, StackTrace _) {
        debugPrint('Quran index stream error: $error');
      },
    );
    _player.durationStream.listen(
      _onDurationChanged,
      onError: (Object error, StackTrace _) {
        debugPrint('Quran duration stream error: $error');
      },
    );
    _player.positionStream.listen(
      _trackRangePosition,
      onError: (Object error, StackTrace _) {
        debugPrint('Quran position stream error: $error');
      },
    );
    _player.positionStream.listen(
      (_) => _reportProgressPeriodically(),
      onError: (Object error, StackTrace _) {
        debugPrint('Quran position stream error: $error');
      },
    );
    _player.positionDiscontinuityStream.listen(
      _onPositionDiscontinuity,
      onError: (Object error, StackTrace _) {
        debugPrint('Quran discontinuity stream error: $error');
      },
    );
    _player.processingStateStream.listen(
      (state) {
        if (state == ProcessingState.ready ||
            state == ProcessingState.buffering) {
          // Re-arm only after the player has actually left `completed`,
          // so a seek-to-start that briefly echoes completion can't
          // immediately start another pass.
          _rangeEndArmed = true;
        }
        if (state != ProcessingState.completed) return;
        if (_intent == _PlayIntent.range && _rangeAyahs != null) {
          if (!_rangeEndArmed) return;
          _rangeEndArmed = false;
          unawaited(_handleRangeFinished());
          return;
        }
        if (_intent == _PlayIntent.surah && _surahRepeatsLeft != 0) {
          // The previous source ending while a new one loads is not a pass
          // of the surah on screen.
          if (!_sourceReady || _replayingSurah) return;
          unawaited(_replaySurah());
          return;
        }
        final sleepNow = sleepTimer.value != null && _sleepsAtEnd;
        if (sleepNow) cancelSleepTimer();
        final next = nextSurah;
        if (_intent == _PlayIntent.surah && next != null) {
          if (sleepNow || stopAtEnd.value) {
            _reportStartOf(next);
            unawaited(_pauseAndRewind());
            return;
          }
          // Whole-surah playback finished — automatically continue with the
          // next surah rather than stopping.
          unawaited(_skipSafely(() => playSurah(next)));
          return;
        }
        // The last surah (114, or the reciter's last) finished: reset to the
        // start and pause rather than wrapping around.
        _progressController.add(null);
        unawaited(_pauseAndRewind());
      },
      onError: (Object error, StackTrace _) {
        debugPrint('Quran processing state error: $error');
      },
    );
  }

  final AudioPlayer _player = AudioPlayer();

  // Guards against the crash caused by rapid "next"/"previous" taps: each
  // call to `playSurah`/`playAyahRange` grabs a fresh token and an
  // exclusive slot on `_playerLock` before touching `_player`. A call whose
  // token has been superseded by a newer one (by the time its own awaits
  // resolve) aborts instead of racing a concurrent `setUrl`/`play` against
  // the same underlying `AudioPlayer`, which is what was crashing the app.
  int _playToken = 0;
  Future<void> _playerLock = Future.value();

  Future<void> _runExclusive(Future<void> Function() action) async {
    final previous = _playerLock;
    final completer = Completer<void>();
    _playerLock = completer.future;
    await previous;
    try {
      await action();
    } finally {
      completer.complete();
    }
  }

  int _currentSurah = kFirstSurahNumber;
  Reciter? _currentReciter;

  /// The latest requested surah/range is loaded in the player. False from the
  /// moment a new one is requested, while the previous source may still be
  /// audible and still report its own position.
  bool _sourceReady = false;

  /// The latest requested surah/range could not be loaded, so [play] has to
  /// load it again.
  bool _loadFailed = false;

  /// What the user last asked for while a source loads: pausing during the
  /// load must not be undone when it finishes.
  bool _playWhenReady = false;

  /// The reciter changed while paused: the loaded audio is still the old
  /// reciter's, so the next [play] loads the new one.
  bool _reloadOnPlay = false;

  /// How far into the surah (0..1) the load in progress should start.
  double _startFraction = 0;
  bool _arabicTitles = true;
  _PlayIntent _intent = _PlayIntent.none;
  Uri? _currentArtUri;

  // Practice-loop for the current range. Null repeats until the user stops;
  // 1 (the default) plays the range through once. Owned here, not by the
  // page that started playback, so a repeat seek can't race the player's
  // own completion handling.
  int? _repeatTarget = 1;
  int _completedPlays = 0;
  bool _rangeEndArmed = true;
  final RangePassTracker _passTracker = RangePassTracker();
  bool _finishingRange = false;

  // Same idea for whole-surah playback: how many more times the current surah
  // starts over before continuing with the next one. Null repeats until the
  // user stops.
  int? _surahRepeatsLeft = 0;

  /// The surah is being rewound for its next pass. A completion reported
  /// before that seek lands is not another pass.
  bool _replayingSurah = false;

  /// How many more times the current surah or range starts over once this pass
  /// ends: 0 is no repeat, null repeats until the user stops.
  final ValueNotifier<int?> repeatsLeft = ValueNotifier(0);

  /// Whether a surah, once its repeats are done, pauses instead of going on
  /// to the next one. Unlike the end-of-surah [sleepTimer] it stays on.
  final ValueNotifier<bool> stopAtEnd = ValueNotifier(false);

  // Non-null while playing a specific ayah range (from `playAyahRange`);
  // null while playing a whole surah (from `playSurah`). Holds the ordered
  // list of ayah numbers in the selected range, with `_rangeIndex` pointing
  // at the one currently loaded.
  List<int>? _rangeAyahs;
  int _rangeIndex = 0;

  /// Bumped whenever a newer skip or a new load should cancel a skip that is
  /// still waiting for the player to leave the loading state.
  int _rangeSeekSerial = 0;
  List<String> _rangeUrls = [];

  // Duration of each range ayah's clip, filled in as it loads (Duration.zero
  // until then) — lets the UI show one continuous position/duration for the
  // whole range instead of resetting to 0 every time playback moves to the
  // next ayah's separate audio file.
  List<Duration> _rangeDurations = [];

  // Not closed: this handler lives for the app's process lifetime, same as
  // `_player` above — there's no point in the app's life where it should stop
  // being listenable.
  final StreamController<void> _openNowPlayingController =
      StreamController<void>.broadcast();

  /// Fires when the Android floating bubble is tapped — see
  /// BubbleOverlayService.kt, which reaches this through the app's existing
  /// MediaSession via `MediaControllerCompat.sendCustomAction('openNowPlaying')`.
  Stream<void> get openNowPlayingRequests => _openNowPlayingController.stream;

  final StreamController<ListeningProgress?> _progressController =
      StreamController<ListeningProgress?>.broadcast();

  /// Where listening has got to: every few seconds while playing, and on pause
  /// and stop. Null once there is nothing left to continue.
  Stream<ListeningProgress?> get progressUpdates => _progressController.stream;

  static const Duration _progressInterval = Duration(seconds: 10);
  DateTime _lastProgressReport = DateTime.fromMillisecondsSinceEpoch(0);

  /// The running sleep timer, or null.
  final ValueNotifier<SleepTimer?> sleepTimer = ValueNotifier(null);
  Timer? _sleepCountdown;

  final StreamController<void> _playbackFailureController =
      StreamController<void>.broadcast();

  /// Fires when a load that no page is waiting on fails (skip, auto-advance,
  /// reciter change, or play from the notification), so the app can say so.
  Stream<void> get playbackFailures => _playbackFailureController.stream;

  /// Exposed for UI convenience (seek bar position stream) — the handler
  /// remains the only thing that calls play/pause/seek on it directly.
  AudioPlayer get player => _player;

  int get currentSurah => _currentSurah;
  Reciter? get currentReciter => _currentReciter;

  /// Whether the current/last playback is an ayah range rather than a whole
  /// surah. Drives the Now Playing page and FAB's range-aware UI.
  bool get isRangeMode => _rangeAyahs != null;

  /// The ayah currently loaded, when in range mode.
  int? get currentRangeAyah => _rangeAyahs?[_rangeIndex];
  int? get rangeStart => _rangeAyahs?.first;
  int? get rangeEnd => _rangeAyahs?.last;

  /// The surahs that skipping leads to, passing over any the current reciter
  /// has no recording of; null at either end.
  int? get nextSurah =>
      QuranAudioService.nextSurah(_currentReciter?.relativePath, _currentSurah);
  int? get previousSurah => QuranAudioService.previousSurah(
    _currentReciter?.relativePath,
    _currentSurah,
  );

  /// Checked before anything changes, so a refused request leaves what is
  /// already playing alone.
  void _requireRecording(int surah, Reciter? reciter) {
    final key = (reciter ?? _currentReciter)?.relativePath;
    if (key != null && !QuranAudioService.hasSurah(key, surah)) {
      throw SurahNotRecordedException(surah, key);
    }
  }

  bool get hasNextInRange =>
      _rangeAyahs != null && _rangeIndex < _rangeAyahs!.length - 1;
  bool get hasPreviousInRange => _rangeAyahs != null && _rangeIndex > 0;

  /// The loaded source is paused mid-playback (or rewound to the start after
  /// finishing) and [play] can continue it. False while idle, completed, or
  /// still loading — those need a fresh [playSurah]/[playAyahRange].
  bool get canResume {
    if (_intent == _PlayIntent.none) return false;
    if (_reloadOnPlay) return true;
    switch (_player.processingState) {
      case ProcessingState.ready:
      case ProcessingState.buffering:
        return true;
      case ProcessingState.loading:
      case ProcessingState.idle:
      case ProcessingState.completed:
        return false;
    }
  }

  /// Whether the loaded range is exactly [fromAyah]..[toAyah] of
  /// [chapterNumber]. Used so a pause/play on the same selection resumes
  /// instead of building a new player source — reloading on every tap is
  /// what crashed playback after a few repeats.
  bool matchesRange(int chapterNumber, int fromAyah, int toAyah) {
    final ayahs = _rangeAyahs;
    if (_intent != _PlayIntent.range ||
        _currentSurah != chapterNumber ||
        ayahs == null ||
        ayahs.isEmpty) {
      return false;
    }
    final start = fromAyah <= toAyah ? fromAyah : toAyah;
    final end = fromAyah <= toAyah ? toAyah : fromAyah;
    return ayahs.first == start && ayahs.last == end;
  }

  /// Updates how many times the current range plays through. Null repeats
  /// until the user stops. Takes effect on the next time the range ends,
  /// including a range that's already playing.
  void setRepeatTarget(int? target) {
    _repeatTarget = target;
    _publishRepeatsLeft();
    unawaited(_syncRangeLoopMode());
  }

  /// Plays the current surah or range [times] more times after this pass
  /// ends; null repeats until the user stops. Applies to what is loaded now:
  /// another surah starts without repeating.
  void setRepeatsLeft(int? times) {
    // Repeating forever never reaches the end that these wait for. A few
    // repeats do, so then playback stops after the last of them.
    if (times == null) {
      if (sleepTimer.value != null && _sleepsAtEnd) cancelSleepTimer();
      if (!isRangeMode) _saveStopAtEnd(false);
    }
    if (isRangeMode) {
      setRepeatTarget(times == null ? null : _completedPlays + 1 + times);
      return;
    }
    _surahRepeatsLeft = times;
    _publishRepeatsLeft();
  }

  /// Chooses between pausing and going on to the next surah at the end.
  void setStopAtEnd(bool stop) {
    if (stop && repeatsLeft.value == null) setRepeatsLeft(0);
    _saveStopAtEnd(stop);
  }

  void _saveStopAtEnd(bool stop) {
    if (stopAtEnd.value == stop) return;
    stopAtEnd.value = stop;
    unawaited(
      PlayerPreferencesService.saveStopAtEnd(stop).catchError((Object e) {
        debugPrint('Quran stop-at-end save failed: $e');
      }),
    );
  }

  /// Applies the choice made in an earlier session.
  Future<void> restoreStopAtEnd() async {
    try {
      stopAtEnd.value = await PlayerPreferencesService.loadStopAtEnd();
    } catch (e) {
      debugPrint('Quran stop-at-end restore failed: $e');
    }
  }

  void _publishRepeatsLeft() {
    repeatsLeft.value =
        isRangeMode
            ? rangeRepeatsLeft(
              repeatTarget: _repeatTarget,
              completedPlays: _completedPlays,
            )
            : _surahRepeatsLeft;
  }

  /// Sum of the durations of range ayahs already finished — the offset to
  /// add to the current clip's live position to get one continuous "elapsed
  /// time" across the whole selected range.
  Duration get rangeElapsedBeforeCurrent {
    var total = Duration.zero;
    for (var i = 0; i < _rangeIndex && i < _rangeDurations.length; i++) {
      total += _rangeDurations[i];
    }
    return total;
  }

  /// Best-effort total duration of the whole selected range: known clip
  /// durations summed, with any not-yet-loaded clips estimated using the
  /// average of the ones already known (refines as more of the range plays).
  /// The current clip falls back to the player's own live `duration` before
  /// the average estimate — its metadata is often available slightly before
  /// `_rangeDurations` is updated, and using it keeps the total from ever
  /// under-shooting the live elapsed position for an unusually long ayah.
  Duration get rangeTotalDuration {
    if (_rangeDurations.isEmpty) return Duration.zero;
    final avg = _averageKnownRangeDuration();
    var total = Duration.zero;
    for (var i = 0; i < _rangeDurations.length; i++) {
      final known = _rangeDurations[i];
      if (known > Duration.zero) {
        total += known;
      } else if (i == _rangeIndex &&
          (_player.duration ?? Duration.zero) > Duration.zero) {
        total += _player.duration!;
      } else {
        total += avg;
      }
    }
    return total;
  }

  Duration _averageKnownRangeDuration() {
    final known = _rangeDurations.where((d) => d > Duration.zero).toList();
    if (known.isEmpty) return Duration.zero;
    return known.reduce((a, b) => a + b) ~/ known.length;
  }

  /// Seeks to [target] on the whole range's continuous timeline (see
  /// [rangeElapsedBeforeCurrent]/[rangeTotalDuration]) — switching to
  /// whichever ayah clip that falls in and seeking within it, estimating
  /// clip length for any ayah not yet loaded.
  Future<void> seekInRange(Duration target) async {
    final ayahs = _rangeAyahs;
    if (ayahs == null || ayahs.isEmpty) return;
    final avg = _averageKnownRangeDuration();
    var remaining = target < Duration.zero ? Duration.zero : target;
    for (var i = 0; i < ayahs.length; i++) {
      final itemDuration =
          _rangeDurations[i] > Duration.zero ? _rangeDurations[i] : avg;
      final isLast = i == ayahs.length - 1;
      if (remaining <= itemDuration || isLast) {
        try {
          await _player.seek(remaining, index: i);
        } catch (e) {
          debugPrint('Quran range seek failed: $e');
        }
        return;
      }
      remaining -= itemDuration;
    }
  }

  /// Elapsed time of what is playing: the surah, or the whole ayah range.
  Duration get timelinePosition =>
      isRangeMode
          ? rangeElapsedBeforeCurrent + _player.position
          : _player.position;

  /// Total time of what is playing. A range's total is a running estimate, so
  /// it never reads less than what has already elapsed.
  Duration get timelineDuration {
    final total =
        isRangeMode ? rangeTotalDuration : (_player.duration ?? Duration.zero);
    final position = timelinePosition;
    return total < position ? position : total;
  }

  /// Seeks on the timeline of [timelinePosition]/[timelineDuration].
  Future<void> seekTimeline(Duration target) {
    final max = timelineDuration;
    final clamped =
        target < Duration.zero ? Duration.zero : (target > max ? max : target);
    return isRangeMode ? seekInRange(clamped) : seek(clamped);
  }

  /// Arabic vs English names on the OS notification / lock-screen.
  void setArabicTitles(bool arabic) {
    if (_arabicTitles == arabic) return;
    _arabicTitles = arabic;
    final current = mediaItem.value;
    if (current == null) return;
    mediaItem.add(
      current.copyWith(
        title: _titleFor(_currentSurah),
        artist: _reciterLabel(_currentReciter),
      ),
    );
  }

  String? _reciterLabel(Reciter? reciter) {
    if (reciter == null) return null;
    return _arabicTitles && reciter.arabicName.isNotEmpty
        ? reciter.arabicName
        : reciter.name;
  }

  String _titleFor(int number) =>
      surahDisplayName(number, arabic: _arabicTitles);

  /// Best-effort: never throws. A failure to generate/load the reciter's
  /// notification artwork must never block playback itself.
  Future<Uri?> _artUriFor(Reciter? reciter) async {
    if (reciter == null) return null;
    try {
      return await reciterAvatarArtUri(reciter.id, reciter.name);
    } catch (_) {
      return null;
    }
  }

  /// Plays [chapterNumber] (clamped 1..114) with [reciter] (falls back to the
  /// last-used reciter). Notification title is always the real surah name.
  /// [startFraction] (0..1) starts partway through (reciter changes).
  /// [repeats] is how many more times it plays before the next surah; null
  /// repeats until the user stops.
  /// Throws [SurahNotRecordedException] if the reciter never recorded it.
  Future<void> playSurah(
    int chapterNumber, {
    Reciter? reciter,
    double startFraction = 0,
    int? repeats = 0,
  }) async {
    final clamped = chapterNumber.clamp(kFirstSurahNumber, kLastSurahNumber);
    _requireRecording(clamped, reciter);
    final token = ++_playToken;
    _rangeSeekSerial++;
    _intent = _PlayIntent.surah;
    _beginLoad(startFraction: startFraction);
    _currentSurah = clamped;
    _rangeAyahs = null;
    _rangeIndex = 0;
    _rangeDurations = [];
    _rangeUrls = [];
    _repeatTarget = 1;
    _completedPlays = 0;
    _surahRepeatsLeft = repeats;
    _publishRepeatsLeft();
    if (reciter != null) _currentReciter = reciter;

    final currentReciter = _currentReciter;

    // Publish the new title immediately, before the URL/art even start
    // resolving. Without this, the displayed title lags behind
    // `_currentSurah` while those awaits are in flight — long enough that a
    // manual skip tap landing in that window reads the already-updated
    // `_currentSurah` and computes one surah further than what's on screen,
    // looking like it skipped two surahs at once (most visible when this
    // races the auto-advance-on-completion below).
    final previousItem = mediaItem.value;
    mediaItem.add(
      MediaItem(
        id: previousItem?.id ?? '',
        title: _titleFor(clamped),
        artist: _reciterLabel(currentReciter),
        artUri: previousItem?.artUri,
        extras: {'chapterNumber': clamped},
      ),
    );

    final urlFuture = QuranAudioService.getChapterAudioUrl(
      clamped,
      reciterId: currentReciter?.relativePath,
    );
    final artFuture = _artUriFor(currentReciter);
    final url = await urlFuture;
    final artUri = await artFuture;
    if (token != _playToken) return; // superseded by a newer request

    mediaItem.add(
      MediaItem(
        id: url,
        title: _titleFor(clamped),
        artist: _reciterLabel(currentReciter),
        artUri: artUri,
        extras: {'chapterNumber': clamped},
      ),
    );

    // `_player.setUrl()` below is a real network fetch of the audio file —
    // it can take seconds, and once started it can't be cancelled. Without
    // this settle window, a burst of rapid skip taps each grab the
    // exclusive lock in turn and each fully load their (soon-to-be-discarded)
    // audio before the next one gets a turn, so the real, audible track can
    // lag the displayed title by however many wasted loads came before it —
    // or, if one of those loads stalls, never catch up at all. Waiting here
    // lets a newer tap supersede this one (via the token check just below)
    // before any network request is made, so a fast burst costs one real
    // load — for the final target — instead of one per tap.
    await Future.delayed(const Duration(milliseconds: 250));
    if (token != _playToken) return; // superseded during the settle window

    await _runExclusive(() async {
      // Loops instead of returning on staleness: if a burst of taps is
      // spread out wider than the settle window above, more than one of
      // them can independently reach this point and queue up behind each
      // other on `_runExclusive`, each about to load real (uncancellable)
      // audio that's already known to be discarded by the time its turn
      // comes. Rather than let a stale call queue its own doomed load, only
      // ever act on whichever target is *current* right now, and if that
      // changes again mid-load, re-fetch and retry in place — so no matter
      // how the taps are spaced, only ever one real load is in flight, and
      // it's always chasing the latest tap rather than an abandoned one.
      var loopToken = token;
      var loopClamped = clamped;
      var loopUrl = url;
      var interruptedRetries = 0;
      while (true) {
        if (_intent != _PlayIntent.surah) return;
        if (loopToken != _playToken) {
          // A range request (or a stop) took the token. Don't adopt it and
          // load a surah over that — the range loader owns the player now.
          if (_intent != _PlayIntent.surah) return;
          loopToken = _playToken;
          loopClamped = _currentSurah;
          final loopReciter = _currentReciter;
          loopUrl = await QuranAudioService.getChapterAudioUrl(
            loopClamped,
            reciterId: loopReciter?.relativePath,
          );
          if (loopToken != _playToken || _intent != _PlayIntent.surah) {
            continue;
          }
          final loopArtUri = await _artUriFor(loopReciter);
          if (loopToken != _playToken || _intent != _PlayIntent.surah) {
            continue;
          }
          mediaItem.add(
            MediaItem(
              id: loopUrl,
              title: _titleFor(loopClamped),
              artist: _reciterLabel(loopReciter),
              artUri: loopArtUri,
              extras: {'chapterNumber': loopClamped},
            ),
          );
        }
        try {
          // A range practice loop may have left the player looping; a
          // surah must complete so playback can continue to the next one.
          await _player.setLoopMode(LoopMode.off);
          final duration = await _player
              .setUrl(loopUrl)
              .timeout(_kAudioLoadTimeout);
          if (loopToken != _playToken) continue; // resync to the latest tap
          if (duration != null && _startFraction > 0) {
            await _player.seek(duration * _startFraction);
            if (loopToken != _playToken) continue;
          }
          _sourceReady = true;
          _publishSurahDuration(duration);
          // `play()`'s Future does not complete until playback pauses or
          // ends (documented just_audio behavior) — awaiting it here would
          // hold this critical section for the rest of the track's runtime,
          // blocking every future skip/play request behind it. We only need
          // playback to *start*, so fire-and-forget it. Errors are swallowed
          // inside `_startPlayback`: an interrupted play used to escape as
          // an uncaught async error and crash the app.
          if (_playWhenReady) _startPlayback();
          if (loopToken == _playToken) return; // stable — done
        } catch (e) {
          // Skipping to the next surah while this file is still loading
          // aborts the in-flight prepare. just_audio surfaces that as
          // "Connection aborted". Retry the load that is still current;
          // never let the cancellation escape as an app-wide error.
          if (isRecoverablePlaybackError(e)) {
            final stillCurrent =
                loopToken == _playToken && _intent == _PlayIntent.surah;
            if (!stillCurrent) {
              interruptedRetries = 0;
              continue;
            }
            if (interruptedRetries >= 2) {
              debugPrint('Quran load interrupted: $e');
              _markLoadFailed();
              return;
            }
            interruptedRetries++;
            continue;
          }
          interruptedRetries = 0;
          // A genuine load/play failure (bad connection, dead URL) must
          // surface to the caller so the UI can show an error and offer a
          // retry — only a request superseded by a newer one is silently
          // retried against the newer target instead.
          if (loopToken == _playToken && _intent == _PlayIntent.surah) {
            _markLoadFailed();
            rethrow;
          }
        }
      }
    });
  }

  /// Plays ayahs [fromAyah]..[toAyah] (inclusive, order-independent) of
  /// [chapterNumber] back-to-back with [reciter] (falls back to the
  /// last-used reciter). Reciters without true per-ayah recordings fall back
  /// to the whole-surah file for each step (same behavior as single-verse
  /// playback elsewhere in the app).
  ///
  /// The whole selection is one playlist. Stepping to the next ayah used to
  /// call `setUrl` from the completion listener; after a few verses that
  /// overlapping load threw an uncaught player error and crashed the app.
  /// [repeatTarget] null repeats until the user stops; the default plays once.
  /// [initialIndex] starts partway through the range (reciter changes).
  Future<void> playAyahRange(
    int chapterNumber, {
    required int fromAyah,
    required int toAyah,
    Reciter? reciter,
    int initialIndex = 0,
    int? repeatTarget = 1,
  }) async {
    final clampedSurah = chapterNumber.clamp(
      kFirstSurahNumber,
      kLastSurahNumber,
    );
    _requireRecording(clampedSurah, reciter);
    final start = fromAyah <= toAyah ? fromAyah : toAyah;
    final end = fromAyah <= toAyah ? toAyah : fromAyah;
    final ayahs = [for (var ayah = start; ayah <= end; ayah++) ayah];
    final index = initialIndex.clamp(0, ayahs.length - 1);
    final token = ++_playToken;
    _rangeSeekSerial++;
    _intent = _PlayIntent.range;
    _beginLoad();
    _repeatTarget = repeatTarget;
    _completedPlays = 0;
    _rangeEndArmed = true;
    _passTracker.reset();
    _currentSurah = clampedSurah;
    if (reciter != null) _currentReciter = reciter;
    _rangeAyahs = ayahs;
    _rangeIndex = index;
    _surahRepeatsLeft = 0;
    _publishRepeatsLeft();
    _rangeDurations = List<Duration>.filled(ayahs.length, Duration.zero);
    // Cleared until this request's URLs arrive, so a stale load still
    // inside `_runExclusive` bails instead of playing the previous range.
    _rangeUrls = [];

    final currentReciter = _currentReciter;
    _publishRangeMediaItem(artUri: _currentArtUri);

    final urlsFuture = Future.wait([
      for (final ayah in ayahs)
        QuranAudioService.getVerseAudioUrl(
          clampedSurah,
          ayah,
          reciterId: currentReciter?.relativePath,
        ),
    ]);
    final artFuture = _artUriFor(currentReciter);
    final urls = await urlsFuture;
    final artUri = await artFuture;
    if (token != _playToken) return;

    _rangeUrls = urls;
    _currentArtUri = artUri;
    _publishRangeMediaItem(artUri: artUri);

    // See the matching comment in playSurah: settle briefly so a rapid
    // burst of play taps only pays for one real network load.
    await Future.delayed(const Duration(milliseconds: 250));
    if (token != _playToken) return;

    await _runExclusive(() async {
      var loopToken = token;
      var interruptedRetries = 0;
      while (true) {
        if (_intent != _PlayIntent.range) return;
        final loopAyahs = _rangeAyahs;
        final loopUrls = _rangeUrls;
        if (loopAyahs == null ||
            loopUrls.isEmpty ||
            loopUrls.length != loopAyahs.length) {
          return;
        }
        if (loopToken != _playToken) {
          loopToken = _playToken;
          continue;
        }
        try {
          final playlist = ConcatenatingAudioSource(
            children: [
              for (final url in loopUrls) AudioSource.uri(Uri.parse(url)),
            ],
          );
          final startIndex = _rangeIndex.clamp(0, loopUrls.length - 1);
          await _player.setLoopMode(
            rangeLoopModeFor(
              ayahCount: loopAyahs.length,
              repeatTarget: _repeatTarget,
              completedPlays: _completedPlays,
            ),
          );
          final duration = await _player
              .setAudioSource(
                playlist,
                initialIndex: startIndex,
                initialPosition: Duration.zero,
              )
              .timeout(_kAudioLoadTimeout);
          if (loopToken != _playToken || _intent != _PlayIntent.range) {
            continue;
          }
          if (duration != null && startIndex < _rangeDurations.length) {
            _rangeDurations[startIndex] = duration;
          }
          _sourceReady = true;
          _publishRangeMediaItem();
          if (_playWhenReady) _startPlayback();
          if (loopToken == _playToken) return;
        } catch (e) {
          if (isRecoverablePlaybackError(e)) {
            final stillCurrent =
                loopToken == _playToken && _intent == _PlayIntent.range;
            if (!stillCurrent) {
              interruptedRetries = 0;
              continue;
            }
            if (interruptedRetries >= 2) {
              debugPrint('Quran load interrupted: $e');
              _markLoadFailed();
              return;
            }
            interruptedRetries++;
            continue;
          }
          interruptedRetries = 0;
          if (loopToken == _playToken && _intent == _PlayIntent.range) {
            _markLoadFailed();
            rethrow;
          }
        }
      }
    });
  }

  void _beginLoad({double startFraction = 0}) {
    _sourceReady = false;
    _loadFailed = false;
    _reloadOnPlay = false;
    _playWhenReady = true;
    _startFraction = startFraction.clamp(0.0, 1.0);
  }

  void _markLoadFailed() {
    _loadFailed = true;
    // `playing` stays true across a failed load, which would leave a pause
    // button on screen with nothing playing.
    unawaited(_player.pause().catchError((Object _) {}));
  }

  /// Gives the notification / lock screen the length it needs to draw its
  /// progress bar.
  void _publishSurahDuration(Duration? duration) {
    final item = mediaItem.value;
    if (item == null || duration == null || duration <= Duration.zero) return;
    if (item.duration == duration) return;
    mediaItem.add(item.copyWith(duration: duration));
  }

  void _publishRangeMediaItem({Uri? artUri}) {
    final ayahs = _rangeAyahs;
    if (ayahs == null || ayahs.isEmpty) return;
    final index = _rangeIndex.clamp(0, ayahs.length - 1);
    final url =
        index < _rangeUrls.length
            ? _rangeUrls[index]
            : (mediaItem.value?.id ?? '');
    final duration =
        index < _rangeDurations.length ? _rangeDurations[index] : Duration.zero;
    mediaItem.add(
      MediaItem(
        id: url,
        title: _titleFor(_currentSurah),
        duration: duration > Duration.zero ? duration : null,
        artist: _reciterLabel(_currentReciter),
        artUri: artUri ?? _currentArtUri,
        extras: {
          'chapterNumber': _currentSurah,
          'ayahNumber': ayahs[index],
          'rangeStart': ayahs.first,
          'rangeEnd': ayahs.last,
        },
      ),
    );
  }

  void _onRangeIndexChanged(int? index) {
    final ayahs = _rangeAyahs;
    if (_intent != _PlayIntent.range || ayahs == null || index == null) {
      return;
    }
    if (index < 0 || index >= ayahs.length || index == _rangeIndex) return;
    // Backup for the discontinuity signal: the looping playlist moved from
    // the last ayah back to the first. A seek there already reset the
    // tracker, so only a real loop counts.
    if (isRangePassWrap(
      previousIndex: _rangeIndex,
      index: index,
      ayahCount: ayahs.length,
    )) {
      _countRangePass();
    }
    _rangeIndex = index;
    _publishRangeMediaItem();
  }

  void _onDurationChanged(Duration? duration) {
    if (_intent == _PlayIntent.surah && _sourceReady) {
      _publishSurahDuration(duration);
      return;
    }
    if (_intent != _PlayIntent.range ||
        duration == null ||
        duration <= Duration.zero) {
      return;
    }
    final index = _player.currentIndex;
    if (index == null || index < 0 || index >= _rangeDurations.length) return;
    _rangeDurations[index] = duration;
    if (index == _rangeIndex && mediaItem.value?.duration != duration) {
      _publishRangeMediaItem();
    }
  }

  /// Counts a finished pass each time the looping player wraps from the last
  /// ayah back to the first, and turns looping off once the pass that just
  /// started is the last one wanted.
  void _onPositionDiscontinuity(PositionDiscontinuity discontinuity) {
    if (discontinuity.reason == PositionDiscontinuityReason.seek) {
      // A seek (user drag, skip, or our own rewind) is never a finished
      // pass; start tracking again from where it landed.
      _passTracker.reset(discontinuity.event.updatePosition);
      return;
    }
    if (discontinuity.reason != PositionDiscontinuityReason.autoAdvance) {
      return;
    }
    final ayahs = _rangeAyahs;
    if (_intent != _PlayIntent.range || ayahs == null) return;
    if (!isRangePassWrap(
      previousIndex: discontinuity.previousEvent.currentIndex,
      index: discontinuity.event.currentIndex,
      ayahCount: ayahs.length,
    )) {
      return;
    }
    _countRangePass();
  }

  void _trackRangePosition(Duration position) {
    final ayahs = _rangeAyahs;
    if (_intent != _PlayIntent.range || ayahs == null || ayahs.isEmpty) {
      return;
    }
    final index = _player.currentIndex;
    final restarted = _passTracker.onPosition(
      position: position,
      duration: _player.duration,
      onLastAyah: index == ayahs.length - 1,
      singleAyah: ayahs.length == 1,
    );
    if (restarted) _bumpCompletedPlays();
  }

  /// One pass of the range finished while looping, reported by any of the
  /// signals above. Counted at most once per pass.
  void _countRangePass() {
    if (_passTracker.onWrap()) _bumpCompletedPlays();
  }

  void _bumpCompletedPlays() {
    _completedPlays++;
    _publishRepeatsLeft();
    unawaited(_syncRangeLoopMode());
  }

  Future<void> _syncRangeLoopMode() async {
    final ayahs = _rangeAyahs;
    if (_intent != _PlayIntent.range || ayahs == null) return;
    final mode = rangeLoopModeFor(
      ayahCount: ayahs.length,
      repeatTarget: _repeatTarget,
      completedPlays: _completedPlays,
    );
    if (_player.loopMode == mode) return;
    try {
      await _player.setLoopMode(mode);
    } catch (e) {
      debugPrint('Quran loop mode update failed: $e');
    }
  }

  /// The playlist reached its end — normally only on the last pass, since
  /// earlier passes loop natively. Rewinds and pauses; if looping was turned
  /// off too late to catch a pass that should repeat, starts it again by
  /// seeking instead. Runs outside the completion callback so a seek can't
  /// re-enter it.
  Future<void> _handleRangeFinished() async {
    if (_finishingRange) return;
    if (_intent != _PlayIntent.range || _rangeAyahs == null) return;
    _finishingRange = true;
    final token = _playToken;
    try {
      final repeat = shouldReplayRange(
        repeatTarget: _repeatTarget,
        completedPlays: _completedPlays,
      );
      _passTracker.reset();
      if (repeat) {
        _completedPlays++;
        _publishRepeatsLeft();
        await _syncRangeLoopMode();
        await _player.seek(Duration.zero, index: 0);
        if (token != _playToken || _intent != _PlayIntent.range) return;
        _startPlayback();
        return;
      }
      _completedPlays = 0;
      _publishRepeatsLeft();
      if (_sleepsAtEnd) cancelSleepTimer();
      if (_rangeAyahs!.length > 1) _progressController.add(null);
      await _player.pause();
      if (token != _playToken || _intent != _PlayIntent.range) return;
      await _player.seek(Duration.zero, index: 0);
      // Re-arm looping so resuming the rewound range repeats again.
      await _syncRangeLoopMode();
    } catch (e) {
      debugPrint('Quran range finished with error: $e');
    } finally {
      _finishingRange = false;
    }
  }

  /// The surah ended with repeats left: starts it over in place.
  Future<void> _replaySurah() async {
    _replayingSurah = true;
    final token = _playToken;
    final left = _surahRepeatsLeft;
    if (left != null) {
      _surahRepeatsLeft = left - 1;
      _publishRepeatsLeft();
    }
    try {
      await _player.seek(Duration.zero);
      if (token != _playToken || _intent != _PlayIntent.surah) return;
      if (_playWhenReady) _startPlayback();
    } catch (e) {
      debugPrint('Quran surah repeat failed: $e');
    } finally {
      _replayingSurah = false;
    }
  }

  Future<void> _pauseAndRewind() async {
    try {
      await _player.pause();
      await _player.seek(Duration.zero);
    } catch (e) {
      debugPrint('Quran rewind failed: $e');
    }
  }

  /// Starts playback without awaiting [AudioPlayer.play]. That future only
  /// completes when playback pauses or ends, and if a newer load interrupts
  /// it the error would otherwise be uncaught.
  void _startPlayback() {
    unawaited(
      _player.play().then(
        (_) {},
        onError: (Object error, StackTrace _) {
          debugPrint('Quran playback error: $error');
        },
      ),
    );
  }

  /// Switches the current surah (or ayah range) to [reciter].
  ///
  /// While playing, it reloads at about the same place instead of starting
  /// the surah over. While paused, it stays paused and the next [play] uses
  /// the new reciter. No-op if nothing is loaded or [reciter] is already the
  /// current one (more than one listener reports the same change).
  ///
  /// If [reciter] has no recording of the loaded surah, it carries on with
  /// the reciter it has; the picker tells the user.
  Future<void> setReciterAndRestartIfPlaying(Reciter reciter) async {
    if (reciter.id == _currentReciter?.id) return;
    if (_intent != _PlayIntent.none &&
        !QuranAudioService.hasSurah(reciter.relativePath, _currentSurah)) {
      return;
    }
    _currentReciter = reciter;
    if (_intent == _PlayIntent.none) return;
    final wantsPlayback = _sourceReady ? _player.playing : _playWhenReady;
    if (wantsPlayback) {
      await _skipSafely(_reloadCurrent);
      return;
    }
    _reloadOnPlay = true;
    final artUri = await _artUriFor(reciter);
    final item = mediaItem.value;
    if (item == null || _currentReciter?.id != reciter.id) return;
    _currentArtUri = artUri;
    mediaItem.add(
      item.copyWith(artist: _reciterLabel(reciter), artUri: artUri),
    );
  }

  void _reportProgressPeriodically() {
    if (!_player.playing) return;
    if (DateTime.now().difference(_lastProgressReport) < _progressInterval) {
      return;
    }
    _reportProgress();
  }

  void _reportProgress() {
    final reciter = _currentReciter;
    if (reciter == null || !_sourceReady) return;
    final ayahs = _rangeAyahs;
    if (_intent == _PlayIntent.range && ayahs != null) {
      // A single ayah on repeat is practice, not something to come back to.
      if (ayahs.length < 2) return;
      _lastProgressReport = DateTime.now();
      _progressController.add(
        ListeningProgress(
          chapterNumber: _currentSurah,
          reciter: reciter,
          rangeStart: ayahs.first,
          rangeEnd: ayahs.last,
          rangeAyah: ayahs[_rangeIndex],
        ),
      );
      return;
    }
    if (_intent != _PlayIntent.surah) return;
    final fraction = _resumeFraction;
    if (fraction <= 0) return;
    _lastProgressReport = DateTime.now();
    _progressController.add(
      ListeningProgress(
        chapterNumber: _currentSurah,
        reciter: reciter,
        fraction: fraction,
        position: _player.position,
      ),
    );
  }

  void _reportStartOf(int surah) {
    final reciter = _currentReciter;
    if (reciter == null) return;
    _progressController.add(
      ListeningProgress(chapterNumber: surah, reciter: reciter),
    );
  }

  /// Plays on from [progress]. Failures are reported on [playbackFailures].
  Future<void> resumeListening(ListeningProgress progress) => _skipSafely(() {
    if (progress.isRange) {
      return playAyahRange(
        progress.chapterNumber,
        fromAyah: progress.rangeStart!,
        toAyah: progress.rangeEnd!,
        initialIndex: progress.rangeAyah! - progress.rangeStart!,
        reciter: progress.reciter,
      );
    }
    return playSurah(
      progress.chapterNumber,
      reciter: progress.reciter,
      startFraction: progress.fraction,
    );
  });

  bool get _sleepsAtEnd => sleepTimer.value?.endsAt == null;

  /// Pauses playback after [delay].
  void startSleepTimer(Duration delay) {
    _sleepCountdown?.cancel();
    final endsAt = DateTime.now().add(delay);
    sleepTimer.value = SleepTimer.at(endsAt);
    _sleepCountdown = Timer(delay, () {
      sleepTimer.value = null;
      // The phone can suspend a paused app and run this much later; it must
      // not cut off something played after the timer was forgotten.
      final late = DateTime.now().difference(endsAt);
      if (late < const Duration(minutes: 1)) unawaited(pause());
    });
  }

  /// Pauses when the surah or range ends, after any repeats still to come.
  /// Endless repeats are dropped, since they would never end.
  void sleepAtEndOfTrack() {
    _sleepCountdown?.cancel();
    sleepTimer.value = const SleepTimer.endOfTrack();
    if (repeatsLeft.value == null) setRepeatsLeft(0);
  }

  void cancelSleepTimer() {
    _sleepCountdown?.cancel();
    _sleepCountdown = null;
    sleepTimer.value = null;
  }

  /// Applies the speed chosen in an earlier session.
  Future<void> restoreSpeed() async {
    try {
      await _applySpeed(await PlayerPreferencesService.loadSpeed());
    } catch (e) {
      debugPrint('Quran speed restore failed: $e');
    }
  }

  @override
  Future<void> setSpeed(double speed) async {
    try {
      await _applySpeed(speed);
      await PlayerPreferencesService.saveSpeed(speed);
    } catch (e) {
      debugPrint('Quran speed change failed: $e');
    }
  }

  Future<void> _applySpeed(double speed) async {
    await _player.setSpeed(speed);
    // The notification's own progress bar advances at the published speed.
    _broadcastState(_player.playbackEvent);
  }

  /// Loads and plays the current surah/range again with [_currentReciter].
  Future<void> _reloadCurrent() {
    final ayahs = _rangeAyahs;
    if (_intent == _PlayIntent.range && ayahs != null && ayahs.isNotEmpty) {
      final perAyah = QuranAudioService.hasPerAyahAudio(
        _currentReciter?.relativePath,
      );
      // Without per-ayah files every step of the range would be the whole
      // surah again, so play the surah once instead.
      if (!perAyah && ayahs.length > 1) return playSurah(_currentSurah);
      return playAyahRange(
        _currentSurah,
        fromAyah: ayahs.first,
        toAyah: ayahs.last,
        initialIndex: _rangeIndex,
        repeatTarget: _repeatTarget,
      );
    }
    return playSurah(
      _currentSurah,
      startFraction: _resumeFraction,
      repeats: _surahRepeatsLeft,
    );
  }

  /// Reciters read at different speeds, so the same share of the surah is the
  /// closest match to "the same place" without per-ayah timings.
  double get _resumeFraction {
    if (!_sourceReady) return _startFraction;
    return resumeFractionFor(
      position: _player.position,
      duration: _player.duration,
    );
  }

  @override
  Future<void> play() async {
    final sourceLost =
        _sourceReady && _player.processingState == ProcessingState.idle;
    if (_intent != _PlayIntent.none &&
        (_reloadOnPlay || _loadFailed || sourceLost)) {
      unawaited(_skipSafely(_reloadCurrent));
      return;
    }
    _playWhenReady = true;
    // Still loading: the loader starts playback once the new source is in.
    if (_intent != _PlayIntent.none && !_sourceReady) return;
    // See the comment in playSurah: `_player.play()`'s Future doesn't
    // complete until playback pauses or ends, so returning it directly here
    // would leave any awaiting caller (including audio_service's own OS
    // media-control handling) hanging for the entire remaining playback.
    _startPlayback();
  }

  @override
  Future<void> pause() async {
    _playWhenReady = false;
    _reportProgress();
    try {
      await _player.pause();
    } catch (e) {
      debugPrint('Quran pause failed: $e');
    }
  }

  @override
  Future<void> seek(Duration position) async {
    try {
      await _player.seek(position);
    } catch (e) {
      debugPrint('Quran seek failed: $e');
    }
  }

  @override
  Future<void> stop() async {
    _reportProgress();
    cancelSleepTimer();
    _playToken++;
    _rangeSeekSerial++;
    _intent = _PlayIntent.none;
    _sourceReady = false;
    _loadFailed = false;
    _reloadOnPlay = false;
    _playWhenReady = false;
    _startFraction = 0;
    _repeatTarget = 1;
    _completedPlays = 0;
    _rangeAyahs = null;
    _rangeIndex = 0;
    _rangeDurations = [];
    _rangeUrls = [];
    _surahRepeatsLeft = 0;
    _publishRepeatsLeft();
    await _player.stop();
    await _player.setLoopMode(LoopMode.off);
    mediaItem.add(null);
    await super.stop();
  }

  @override
  Future<void> skipToNext() => _skipSafely(
    () =>
        _rangeAyahs != null
            ? _stepRange(1)
            : playSurah(nextSurah ?? _currentSurah),
  );

  @override
  Future<void> skipToPrevious() => _skipSafely(
    () =>
        _rangeAyahs != null
            ? _stepRange(-1)
            : playSurah(previousSurah ?? _currentSurah),
  );

  /// Runs a skip action without letting a failure (e.g. a network timeout
  /// loading the next track) become an unhandled exception. The mini player
  /// and OS media controls call `skipToNext`/`skipToPrevious` without
  /// awaiting or catching, so unlike a page's own "play this chapter"
  /// action — which does await `playSurah` directly and shows its own error
  /// snackbar — there's no local error UI for a skip failure to reach; it is
  /// reported on [playbackFailures] instead.
  /// Letting it propagate instead trips the app's global error handler and
  /// replaces the whole screen for what's usually just a transient hiccup
  /// the next tap (or the loop's own self-healing) would recover from.
  Future<void> _skipSafely(Future<void> Function() action) async {
    try {
      await action();
    } catch (e) {
      debugPrint('Quran playback request failed: $e');
      _playbackFailureController.add(null);
    }
  }

  /// Moves within the current ayah range by [delta] (±1), clamped to its
  /// bounds. No-op at either end, same as the surah skip clamp above.
  /// Seeks inside the already-loaded playlist — loading a new URL per step
  /// is what crashed after a few ayahs.
  ///
  /// just_audio ignores [AudioPlayer.seek] while a source is still loading,
  /// so a skip tapped in that window used to do nothing. Wait until the
  /// player can accept the seek, then apply only the latest tap.
  Future<void> _stepRange(int delta) async {
    final ayahs = _rangeAyahs;
    if (ayahs == null || ayahs.isEmpty) return;
    final next = (_rangeIndex + delta).clamp(0, ayahs.length - 1);
    if (next == _rangeIndex) return;
    final serial = ++_rangeSeekSerial;
    _rangeIndex = next;
    _publishRangeMediaItem();
    try {
      if (_player.processingState == ProcessingState.loading) {
        await _player.processingStateStream
            .firstWhere((state) => state != ProcessingState.loading)
            .timeout(const Duration(seconds: 15));
      }
      if (serial != _rangeSeekSerial || _intent != _PlayIntent.range) return;
      await _player.seek(Duration.zero, index: next);
    } catch (e) {
      debugPrint('Quran range skip failed: $e');
    }
  }

  @override
  Future<dynamic> customAction(
    String name, [
    Map<String, dynamic>? extras,
  ]) async {
    if (name == 'openNowPlaying') {
      _openNowPlayingController.add(null);
    }
    return super.customAction(name, extras);
  }

  void _broadcastState(PlaybackEvent event) {
    final playing = _player.playing;
    playbackState.add(
      playbackState.value.copyWith(
        controls: [
          MediaControl.skipToPrevious,
          if (playing) MediaControl.pause else MediaControl.play,
          MediaControl.stop,
          MediaControl.skipToNext,
        ],
        systemActions: const {MediaAction.seek},
        // Previous, play/pause, next (stop only fits the expanded view).
        androidCompactActionIndices: const [0, 1, 3],
        processingState:
            const {
              ProcessingState.idle: AudioProcessingState.idle,
              ProcessingState.loading: AudioProcessingState.loading,
              ProcessingState.buffering: AudioProcessingState.buffering,
              ProcessingState.ready: AudioProcessingState.ready,
              ProcessingState.completed: AudioProcessingState.completed,
            }[_player.processingState] ??
            AudioProcessingState.idle,
        playing: playing,
        updatePosition: _player.position,
        bufferedPosition: _player.bufferedPosition,
        speed: _player.speed,
      ),
    );
  }
}
