import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:eslamy/core/localization/app_localizations.dart';
import 'package:eslamy/features/duas/data/azkar_local_datasource.dart';
import 'package:eslamy/features/duas/data/models/azkar_models.dart';
import 'package:eslamy/features/duas/l10n/azkar_strings.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final source = AzkarLocalDataSource();
  final ar = lookupAppLocalizations(const Locale('ar'));
  final en = lookupAppLocalizations(const Locale('en'));

  List<AzkarItem> inCategory(AzkarDataset data, String id) =>
      data.items.where((i) => i.categoryId == id).toList();

  test('morning and evening hold the full Hisn al-Muslim chapter', () async {
    final data = await source.load();
    final morning = inCategory(data, 'morning');
    final evening = inCategory(data, 'evening');

    expect(morning, hasLength(25));
    expect(evening, hasLength(23));
    expect(data.items.map((i) => i.id).toSet(), hasLength(data.items.length));
    // The other sections are untouched.
    expect(inCategory(data, 'travel'), hasLength(6));

    // Each time of day uses its own wording.
    expect(
      morning.where((i) => i.arabic.contains('أَمْسَيْنَا وَأَمْسَى')),
      isEmpty,
    );
    expect(
      evening.where((i) => i.arabic.contains('أَصْبَحْنَا وَأَصْبَحَ')),
      isEmpty,
    );
    expect(evening.where((i) => i.arabic.contains('هَذَا الْيَوْمِ')), isEmpty);
    expect(
      evening.where((i) => i.translation.contains('morning calling')),
      isEmpty,
    );
  });

  test('a live refresh cannot bring back the short sections', () async {
    const live = AzkarDataset(
      categories: [
        AzkarCategory(id: 'morning', name: 'Morning', description: ''),
        AzkarCategory(id: 'food', name: 'Food', description: ''),
      ],
      items: [
        AzkarItem(
          id: 1,
          categoryId: 'morning',
          title: 'Short',
          arabic: 'x',
          transliteration: '',
          translation: '',
          source: '',
          repeat: 1,
        ),
        AzkarItem(
          id: 2,
          categoryId: 'food',
          title: 'Before Eating',
          arabic: 'y',
          transliteration: '',
          translation: '',
          source: '',
          repeat: 1,
        ),
      ],
    );

    final merged = await source.withDailyAdhkar(live);

    expect(inCategory(merged, 'morning'), hasLength(25));
    expect(inCategory(merged, 'food').single.arabic, 'y');
    expect(merged.categories.where((c) => c.id == 'morning'), hasLength(1));
  });

  test('every bundled heading and source reads in Arabic', () async {
    final latin = RegExp('[A-Za-z]');
    for (final item in (await source.load()).items) {
      expect(localizedAzkarTitle(ar, item), isNotEmpty, reason: item.title);
      expect(
        localizedAzkarSource(ar, item),
        isNot(contains(latin)),
        reason: item.source,
      );
      expect(localizedAzkarTitle(en, item), item.title);
    }
  });
}
