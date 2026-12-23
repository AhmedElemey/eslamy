import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/khatma.dart';
import '../../service/khatma_database.dart';

class KhatmaState {
  const KhatmaState({
    this.current,
    this.finishedCount = 0,
    this.isLoading = false,
  });

  /// The latest khatma, which may be finished. Read it through [Khatma.on],
  /// as the day can change while the app is open.
  final Khatma? current;
  final int finishedCount;
  final bool isLoading;
}

final khatmaProvider = StateNotifierProvider<KhatmaNotifier, KhatmaState>(
  (ref) => KhatmaNotifier(KhatmaDatabase()),
);

class KhatmaNotifier extends StateNotifier<KhatmaState> {
  KhatmaNotifier(this._db) : super(const KhatmaState(isLoading: true)) {
    _loaded = _refresh();
  }

  final KhatmaDatabase _db;
  late final Future<void> _loaded;

  Future<void> _refresh() async {
    final current = await _db.getLatest();
    final finishedCount = await _db.countFinished();
    if (!mounted) return;
    state = KhatmaState(current: current, finishedCount: finishedCount);
  }

  Future<void> start(int days) async {
    await _loaded;
    await _db.start(days: days, now: DateTime.now());
    await _refresh();
  }

  /// Records that every page up to [page] has been read.
  Future<void> setPagesDone(int page) async {
    await _loaded;
    final current = state.current;
    if (current == null) return;
    final updated = current.on(DateTime.now()).withPagesDone(page);
    state = KhatmaState(current: updated, finishedCount: state.finishedCount);
    await _db.save(updated);
    await _refresh();
  }

  /// Like [setPagesDone], but never takes progress back.
  Future<void> markRead(int page) async {
    await _loaded;
    if (page > (state.current?.pagesDone ?? page)) await setPagesDone(page);
  }

  Future<void> cancel() async {
    await _loaded;
    final current = state.current;
    if (current == null) return;
    await _db.delete(current.id);
    await _refresh();
  }
}
