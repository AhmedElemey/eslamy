package com.eslamy.eslamy

import android.content.Intent
import android.location.Geocoder
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.provider.Settings
import android.util.Log
import androidx.core.content.ContextCompat
import com.ryanheise.audioservice.AudioServiceActivity
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.Locale
import kotlin.concurrent.thread

// audio_service requires the launcher Activity to be (or extend)
// AudioServiceActivity so a notification/media-button tap reuses the same
// Flutter engine instead of spinning up a second one.
class MainActivity : AudioServiceActivity() {
    private val bubbleChannelName = "com.eslamy.eslamy/bubble"
    private var bubbleChannel: MethodChannel? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.eslamy.eslamy/place")
            .setMethodCallHandler { call, result ->
                if (call.method == "cityName") {
                    findCity(
                        call.argument<Double>("latitude")!!,
                        call.argument<Double>("longitude")!!,
                        Locale.forLanguageTag(call.argument<String>("language")!!),
                        result,
                    )
                } else {
                    result.notImplemented()
                }
            }
        bubbleChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, bubbleChannelName)
        bubbleChannel?.setMethodCallHandler { call, result ->
            when (call.method) {
                "hasOverlayPermission" -> result.success(canDrawOverlays())
                "requestOverlayPermission" -> {
                    startActivity(
                        Intent(
                            Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
                            Uri.parse("package:$packageName"),
                        ).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
                    )
                    result.success(null)
                }
                "showBubble" -> {
                    // Best-effort: Android 12+ can reject a foreground-service
                    // start with no Activity currently visible (e.g. playback
                    // resuming from the lock-screen/notification while
                    // backgrounded). The bubble is a nice-to-have, so swallow
                    // that rather than let it surface as an opaque
                    // PlatformException with nothing the caller can act on.
                    try {
                        ContextCompat.startForegroundService(
                            this,
                            Intent(this, BubbleOverlayService::class.java),
                        )
                    } catch (e: Exception) {
                        Log.w("BubbleOverlay", "Failed to start bubble overlay service", e)
                    }
                    result.success(null)
                }
                "hideBubble" -> {
                    stopService(Intent(this, BubbleOverlayService::class.java))
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }

    /** The city at a position from the phone's own geocoder, or null when it
     * doesn't know or there is no internet. */
    private fun findCity(
        latitude: Double,
        longitude: Double,
        locale: Locale,
        result: MethodChannel.Result,
    ) {
        thread {
            val city = runCatching {
                @Suppress("DEPRECATION")
                Geocoder(applicationContext, locale)
                    .getFromLocation(latitude, longitude, 1)
                    ?.firstOrNull()
                    ?.let { address ->
                        val names = listOfNotNull(
                            address.locality,
                            address.subAdminArea,
                            address.adminArea,
                        )
                        // Some places only have an Arabic name at the first level,
                        // whatever language is asked for.
                        val arabic = locale.language == "ar"
                        names.firstOrNull { hasArabic(it) == arabic } ?: names.firstOrNull()
                    }
            }.getOrNull()
            runOnUiThread { result.success(city) }
        }
    }

    private fun hasArabic(text: String) =
        text.any { Character.UnicodeBlock.of(it) == Character.UnicodeBlock.ARABIC }

    /** After Back the engine keeps running without an Activity, so a widget tap
     * then arrives here and not in [onNewIntent], where home_widget looks for
     * it. Before Dart listens for taps this does nothing, and Dart asks for the
     * tap itself (initiallyLaunchedFromHomeWidget). */
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        val tapped = intent?.action == HomeWidgetLaunchIntent.HOME_WIDGET_LAUNCH_ACTION
        // Reopening from Recents or recreating the page brings the old tap back.
        val fromHistory =
            (intent?.flags ?: 0) and Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY != 0
        if (tapped && !fromHistory && savedInstanceState == null) {
            flutterEngine?.activityControlSurface?.onNewIntent(intent)
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        handleOpenNowPlayingIntent(intent)
    }

    override fun onStart() {
        super.onStart()
        BubbleOverlayService.appVisible = true
    }

    override fun onStop() {
        BubbleOverlayService.appVisible = false
        super.onStop()
    }

    override fun onResume() {
        super.onResume()
        handleOpenNowPlayingIntent(intent)
    }

    /// Overlay bubble tap sets [EXTRA_OPEN_NOW_PLAYING] so Now Playing still
    /// opens when MediaSession `customAction` never reached Dart (controller
    /// not connected, or navigator not ready on a cold start).
    private fun handleOpenNowPlayingIntent(intent: Intent?) {
        if (intent?.getBooleanExtra(EXTRA_OPEN_NOW_PLAYING, false) != true) return
        intent.putExtra(EXTRA_OPEN_NOW_PLAYING, false)
        window.decorView.post {
            bubbleChannel?.invokeMethod("openNowPlaying", null)
        }
    }

    private fun canDrawOverlays(): Boolean =
        Build.VERSION.SDK_INT < Build.VERSION_CODES.M || Settings.canDrawOverlays(this)

    companion object {
        const val EXTRA_OPEN_NOW_PLAYING = "open_now_playing"
    }
}
