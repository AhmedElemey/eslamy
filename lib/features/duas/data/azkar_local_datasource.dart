import 'dart:convert';
import 'package:flutter/services.dart' show rootBundle;
import 'models/azkar_models.dart';

/// Loads the bundled snapshots: a saved response from UmmahAPI's /api/duas
/// (assets/data/azkar.json), and the full morning and evening adhkar.
class AzkarLocalDataSource {
  /// The dataset for first-run seeding and offline fallback.
  Future<AzkarDataset> load() async =>
      withDailyAdhkar(await _read('assets/data/azkar.json'));

  /// [dataset] with its morning and evening sections replaced by the bundled
  /// ones, which follow chapter 27 of Hisn al-Muslim. UmmahAPI only carries a
  /// handful of them, some cut short, so a live refresh must not win here.
  Future<AzkarDataset> withDailyAdhkar(AzkarDataset dataset) async =>
      dataset.withCategoriesFrom(
        await _read('assets/data/morning_evening_azkar.json'),
      );

  Future<AzkarDataset> _read(String asset) async => AzkarDataset.fromJson(
    jsonDecode(await rootBundle.loadString(asset)) as Map<String, dynamic>,
  );
}
