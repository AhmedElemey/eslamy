import 'package:eslamy/features/quran/models/quran_models.dart';
import 'package:eslamy/features/quran/presentation/controllers/quran_providers.dart';
import 'package:eslamy/features/quran/service/quran_api_service.dart';
import 'package:eslamy/features/settings/presentation/controllers/language_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/sqflite_ffi_setup.dart';

/// Gives back the edition's name as its text.
class _Editions extends QuranApiService {
  int calls = 0;

  @override
  Future<AyahTafsir> getAyahInEdition(int chapter, int verse, String id) async {
    calls++;
    return AyahTafsir(text: id, editionName: id);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(initSqfliteFfiForTests);

  test('the meaning follows the app language on the same day', () async {
    SharedPreferences.setMockInitialValues({});
    final api = _Editions();
    final container = ProviderContainer(
      overrides: [quranApiServiceProvider.overrideWithValue(api)],
    );
    addTearDown(container.dispose);
    Future<String> meaning() async =>
        (await container.read(ayahOfTheDayProvider.future)).translationText;

    final language = container.read(languageProvider.notifier);
    await language.setLanguage(AppLanguage.arabic);
    final arabic = await meaning();
    await language.setLanguage(AppLanguage.italian);
    expect(await meaning(), isNot(arabic));
    expect(await meaning(), 'it.piccardo');

    // The same language again the same day is answered from the saved copy.
    final before = api.calls;
    container.invalidate(ayahOfTheDayProvider);
    expect(await meaning(), 'it.piccardo');
    expect(api.calls, before);
    await language.setLanguage(AppLanguage.arabic);
  });
}
