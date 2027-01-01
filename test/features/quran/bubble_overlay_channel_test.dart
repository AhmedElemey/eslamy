import 'package:eslamy/features/quran/service/bubble_overlay_channel.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // Nothing answers the channel here, as when a headset starts playback while
  // the app is closed. An error would replace the app with its error page.
  test('does nothing while the app has no page open', () async {
    expect(await BubbleOverlayChannel.hasOverlayPermission(), isNull);
    await BubbleOverlayChannel.show();
    await BubbleOverlayChannel.hide();
  });
}
