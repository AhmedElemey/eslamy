import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Flutter does not open widget links as named routes', () {
    final manifest =
        File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
    final mainActivity = RegExp(
      r'<activity\s+android:name="\.MainActivity".*?</activity>',
      dotAll: true,
    ).stringMatch(manifest);
    expect(
      mainActivity,
      matches(
        RegExp(
          r'android:name="flutter_deeplinking_enabled"\s+android:value="false"',
        ),
      ),
    );
  });
}
