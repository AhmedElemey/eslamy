import 'dart:collection';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../service/quran_download_service.dart';

/// Identifies one surah recording: a reciter key plus a surah number.
typedef SurahAudioKey = ({String reciterKey, int surah});

enum SurahDownloadStatus { notDownloaded, queued, downloading, downloaded }

/// What happened to a finished download, for the UI to report.
enum SurahDownloadOutcome { completed, failed, cancelled }

@immutable
class QuranDownloadsState {
  const QuranDownloadsState({
    this.downloaded = const {},
    this.sizes = const {},
    this.progress = const {},
    this.queued = const [],
    this.loaded = false,
  });

  /// reciterKey -> downloaded surah numbers.
  final Map<String, Set<int>> downloaded;

  /// reciterKey -> total bytes on disk.
  final Map<String, int> sizes;

  /// Downloads in flight, with progress 0..1 (or null when the size is
  /// unknown).
  final Map<SurahAudioKey, double?> progress;

  /// Waiting their turn, in order.
  final List<SurahAudioKey> queued;

  /// False until the first scan of the disk finishes.
  final bool loaded;

  SurahDownloadStatus statusOf(String reciterKey, int surah) {
    final key = (reciterKey: reciterKey, surah: surah);
    if (progress.containsKey(key)) return SurahDownloadStatus.downloading;
    if (queued.contains(key)) return SurahDownloadStatus.queued;
    if (downloaded[reciterKey]?.contains(surah) ?? false) {
      return SurahDownloadStatus.downloaded;
    }
    return SurahDownloadStatus.notDownloaded;
  }

  int pendingCountFor(String reciterKey) =>
      progress.keys.where((k) => k.reciterKey == reciterKey).length +
      queued.where((k) => k.reciterKey == reciterKey).length;

  QuranDownloadsState copyWith({
    Map<String, Set<int>>? downloaded,
    Map<String, int>? sizes,
    Map<SurahAudioKey, double?>? progress,
    List<SurahAudioKey>? queued,
    bool? loaded,
  }) {
    return QuranDownloadsState(
      downloaded: downloaded ?? this.downloaded,
      sizes: sizes ?? this.sizes,
      progress: progress ?? this.progress,
      queued: queued ?? this.queued,
      loaded: loaded ?? this.loaded,
    );
  }
}

/// Downloads run one at a time from a queue, so "download all" for a
/// reciter doesn't open 114 connections at once.
class QuranDownloadsNotifier extends StateNotifier<QuranDownloadsState> {
  QuranDownloadsNotifier() : super(const QuranDownloadsState()) {
    refresh();
  }

  final Queue<SurahAudioKey> _queue = Queue();
  final Map<SurahAudioKey, CancelToken> _tokens = {};
  bool _running = false;

  final _outcomes = <void Function(SurahAudioKey, SurahDownloadOutcome)>[];

  /// Called for each download that ends, so pages can show a message.
  /// Returns a function that removes the listener.
  VoidCallback addOutcomeListener(
    void Function(SurahAudioKey key, SurahDownloadOutcome outcome) listener,
  ) {
    _outcomes.add(listener);
    return () => _outcomes.remove(listener);
  }

  Future<void> refresh() async {
    try {
      final all = await QuranDownloadService.listDownloads();
      if (!mounted) return;
      state = state.copyWith(
        downloaded: {for (final r in all) r.reciterKey: r.surahs.toSet()},
        sizes: {for (final r in all) r.reciterKey: r.totalBytes},
        loaded: true,
      );
    } catch (e) {
      debugPrint('Could not list offline downloads: $e');
      if (mounted) state = state.copyWith(loaded: true);
    }
  }

  /// Adds one surah to the download queue (no-op when it is already
  /// downloaded, queued or downloading).
  void download(String reciterKey, int surah) {
    enqueueAll(reciterKey, [surah]);
  }

  /// Adds every listed surah not already downloaded or pending.
  void enqueueAll(String reciterKey, Iterable<int> surahs) {
    var added = false;
    for (final surah in surahs) {
      if (state.statusOf(reciterKey, surah) !=
          SurahDownloadStatus.notDownloaded) {
        continue;
      }
      _queue.add((reciterKey: reciterKey, surah: surah));
      added = true;
    }
    if (!added) return;
    _publishQueue();
    _pump();
  }

  /// Stops one pending or running download.
  void cancel(String reciterKey, int surah) {
    final key = (reciterKey: reciterKey, surah: surah);
    if (_queue.remove(key)) _publishQueue();
    _tokens[key]?.cancel();
  }

  /// Stops every pending and running download of [reciterKey].
  void cancelAllFor(String reciterKey) {
    _queue.removeWhere((k) => k.reciterKey == reciterKey);
    _publishQueue();
    for (final entry in _tokens.entries.toList()) {
      if (entry.key.reciterKey == reciterKey) entry.value.cancel();
    }
  }

  Future<void> delete(String reciterKey, int surah) async {
    await QuranDownloadService.delete(reciterKey, surah);
    await refresh();
  }

  Future<void> deleteReciter(String reciterKey) async {
    cancelAllFor(reciterKey);
    await QuranDownloadService.deleteReciter(reciterKey);
    await refresh();
  }

  void _publishQueue() {
    if (!mounted) return;
    state = state.copyWith(queued: List.unmodifiable(_queue));
  }

  Future<void> _pump() async {
    if (_running) return;
    _running = true;
    try {
      while (_queue.isNotEmpty && mounted) {
        final key = _queue.removeFirst();
        _publishQueue();
        await _runOne(key);
      }
    } finally {
      _running = false;
    }
  }

  Future<void> _runOne(SurahAudioKey key) async {
    final token = CancelToken();
    _tokens[key] = token;
    _setProgress(key, null);
    var lastReported = -1.0;
    SurahDownloadOutcome outcome;
    try {
      await QuranDownloadService.download(
        key.reciterKey,
        key.surah,
        cancelToken: token,
        onProgress: (received, total) {
          if (total <= 0) return;
          final fraction = received / total;
          // Rebuilding on every chunk is wasteful; 1% steps are plenty.
          if (fraction - lastReported < 0.01 && fraction < 1) return;
          lastReported = fraction;
          _setProgress(key, fraction);
        },
      );
      outcome = SurahDownloadOutcome.completed;
    } on DioException catch (e) {
      outcome =
          CancelToken.isCancel(e)
              ? SurahDownloadOutcome.cancelled
              : SurahDownloadOutcome.failed;
      if (outcome == SurahDownloadOutcome.failed) {
        debugPrint(
          'Surah download failed (${key.reciterKey}:${key.surah}): $e',
        );
      }
    } catch (e) {
      debugPrint('Surah download failed (${key.reciterKey}:${key.surah}): $e');
      outcome = SurahDownloadOutcome.failed;
    } finally {
      _tokens.remove(key);
    }
    if (!mounted) return;
    final progress = Map.of(state.progress)..remove(key);
    state = state.copyWith(progress: progress);
    if (outcome == SurahDownloadOutcome.completed) await refresh();
    for (final listener in List.of(_outcomes)) {
      listener(key, outcome);
    }
  }

  void _setProgress(SurahAudioKey key, double? value) {
    if (!mounted) return;
    state = state.copyWith(progress: {...state.progress, key: value});
  }

  @override
  void dispose() {
    for (final token in _tokens.values) {
      token.cancel();
    }
    super.dispose();
  }
}

final quranDownloadsProvider =
    StateNotifierProvider<QuranDownloadsNotifier, QuranDownloadsState>(
      (ref) => QuranDownloadsNotifier(),
    );
