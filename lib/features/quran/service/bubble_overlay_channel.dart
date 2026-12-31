import 'package:flutter/services.dart';

/// Bridge to BubbleOverlayService.kt — the Android-only floating playback
/// bubble. A native `WindowManager` overlay, not a second Flutter engine, so
/// it doesn't hit the Flutter engine bug that made `flutter_overlay_window`'s
/// secondary-isolate content permanently blank. Interaction (tap to open the
/// app, drag-to-bottom to stop) is handled entirely in Kotlin; this channel
/// starts/stops the overlay, checks/requests the overlay permission, and
/// receives `openNowPlaying` from MainActivity when the bubble tap brought
/// the activity to the front without a MediaSession custom action landing.
class BubbleOverlayChannel {
  BubbleOverlayChannel._();

  // MainActivity answers this channel. Playback can start without it, from a
  // headset or the phone's media controls, and then calls do nothing.
  static const MethodChannel _channel = OptionalMethodChannel(
    'com.eslamy.eslamy/bubble',
  );

  /// Null while the app has no page open to show the bubble from.
  static Future<bool?> hasOverlayPermission() =>
      _channel.invokeMethod<bool>('hasOverlayPermission');

  static Future<void> requestOverlayPermission() =>
      _channel.invokeMethod('requestOverlayPermission');

  static Future<void> show() => _channel.invokeMethod('showBubble');

  static Future<void> hide() => _channel.invokeMethod('hideBubble');

  /// Native → Dart: MainActivity invokes this when the overlay bubble's
  /// launch intent carries `open_now_playing` (MediaSession customAction
  /// can be dropped if the controller isn't connected yet).
  static void setOpenNowPlayingHandler(VoidCallback onOpen) {
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'openNowPlaying') {
        onOpen();
      }
    });
  }
}
