import 'dart:async';
import 'dart:math';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/azkar_cache_database.dart';
import '../../data/azkar_local_datasource.dart';
import '../../data/azkar_remote_datasource.dart';
import '../../data/models/azkar_models.dart';

final azkarCacheDatabaseProvider = Provider((ref) => AzkarCacheDatabase());
final azkarLocalDataSourceProvider = Provider((ref) => AzkarLocalDataSource());

/// The two sections people open every day, in the order they are listed.
const dailyAdhkarCategoryIds = ['morning', 'evening'];

List<AzkarCategory> _dailyFirst(List<AzkarCategory> categories) => [
  for (final id in dailyAdhkarCategoryIds)
    ...categories.where((c) => c.id == id),
  ...categories.where((c) => !dailyAdhkarCategoryIds.contains(c.id)),
];

Future<void> _ensureSeeded(
  AzkarCacheDatabase cache,
  AzkarLocalDataSource local,
) async {
  if (await cache.isEmpty()) {
    final seed = await local.load();
    await cache.replaceAll(seed);
  }
}

/// Categories list: cache-first, seeded from the bundled asset on first
/// run, then opportunistically refreshed from UmmahAPI in the background.
/// The UI never blocks on and never surfaces a network error for the
/// refresh — offline users simply keep the bundled snapshot.
class AzkarCategoriesNotifier
    extends StateNotifier<AsyncValue<List<AzkarCategory>>> {
  AzkarCategoriesNotifier(this._cache, this._local, this._remote)
    : super(const AsyncValue.loading()) {
    _load();
  }

  final AzkarCacheDatabase _cache;
  final AzkarLocalDataSource _local;
  final AzkarRemoteDataSource _remote;

  Future<void> _load() async {
    try {
      await _ensureSeeded(_cache, _local);
      if (!mounted) return;
      state = AsyncValue.data(_dailyFirst(await _cache.getCategories()));
    } catch (e, st) {
      if (!mounted) return;
      state = AsyncValue.error(e, st);
    }
    unawaited(_refreshInBackground());
  }

  Future<void> _refreshInBackground() async {
    try {
      final fresh = await _local.withDailyAdhkar(await _remote.fetch());
      await _cache.replaceAll(fresh);
      if (!mounted) return;
      state = AsyncValue.data(_dailyFirst(await _cache.getCategories()));
    } catch (_) {
      // No internet or the API is unreachable — bundled/cached data stands.
    }
  }
}

final azkarCategoriesProvider = StateNotifierProvider<
  AzkarCategoriesNotifier,
  AsyncValue<List<AzkarCategory>>
>((ref) {
  return AzkarCategoriesNotifier(
    ref.watch(azkarCacheDatabaseProvider),
    ref.watch(azkarLocalDataSourceProvider),
    ref.watch(azkarRemoteDataSourceProvider),
  );
});

final azkarItemsProvider = FutureProvider.family<List<AzkarItem>, String>((
  ref,
  categoryId,
) async {
  final cache = ref.watch(azkarCacheDatabaseProvider);
  await _ensureSeeded(cache, ref.watch(azkarLocalDataSourceProvider));
  return cache.getItemsForCategory(categoryId);
});

/// A dua picked deterministically once per calendar day (same seeding
/// approach as Quran's ayahOfTheDayProvider), for the home screen's "Dua of
/// the Day" card. No separate persistence needed — the dataset is already
/// local (sqflite), so re-deriving the same date-seeded index each load is
/// enough to keep the pick stable for the whole day.
final duaOfTheDayProvider = FutureProvider<AzkarItem>((ref) async {
  final items = await loadDuasOfTheDay(
    ref.watch(azkarCacheDatabaseProvider),
    ref.watch(azkarLocalDataSourceProvider),
  );
  if (items.isEmpty) {
    throw StateError('No duas available');
  }
  return pickDuaForDay(items, DateTime.now());
});

/// The duas that [pickDuaForDay] chooses from.
Future<List<AzkarItem>> loadDuasOfTheDay(
  AzkarCacheDatabase cache,
  AzkarLocalDataSource local,
) async {
  await _ensureSeeded(cache, local);
  // Morning and evening adhkar belong to their time of day.
  return (await cache.getAllItems())
      .where((i) => !dailyAdhkarCategoryIds.contains(i.categoryId))
      .toList();
}

AzkarItem pickDuaForDay(List<AzkarItem> items, DateTime day) {
  final dateKey = day.year * 10000 + day.month * 100 + day.day;
  return items[Random(dateKey).nextInt(items.length)];
}
