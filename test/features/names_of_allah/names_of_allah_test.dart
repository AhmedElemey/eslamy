import 'package:flutter_test/flutter_test.dart';

import 'package:eslamy/features/names_of_allah/data/names_of_allah.dart';

void main() {
  test('there are ninety-nine distinct names, each explained', () {
    expect(namesOfAllah, hasLength(99));
    expect(namesOfAllah.map((n) => n.arabic).toSet(), hasLength(99));
    for (final name in namesOfAllah) {
      for (final locale in ['ar', 'en', 'it']) {
        expect(name.meaning(locale), isNotEmpty, reason: name.arabic);
      }
    }
  });
}
