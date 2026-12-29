import 'dart:io';

import 'package:eslamy/core/android_app_id.dart';
import 'package:eslamy/core/notifications/adhan_sound.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('androidAppId is the applicationId the app is built with', () {
    final gradle = File('android/app/build.gradle.kts').readAsStringSync();
    expect(gradle, contains('applicationId = "$androidAppId"'));
  });

  test('downloaded adhans point at the provider in the manifest', () {
    final manifest =
        File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
    expect(manifest, contains(r'android:authorities="${applicationId}.adhan"'));
    final sound =
        const AdhanSound(voice: AdhanVoice.nafees).androidSound
            as UriAndroidNotificationSound;
    expect(sound.sound, 'content://$androidAppId.adhan/nafees.mp3');
  });
}
