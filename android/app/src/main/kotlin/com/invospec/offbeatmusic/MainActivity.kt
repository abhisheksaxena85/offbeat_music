package com.invospec.offbeatmusic

import android.content.Intent
import android.os.Build
import android.os.Bundle
import com.invospec.offbeatmusic.library.MusicLibraryPlugin
import com.invospec.offbeatmusic.player.CastServerPlugin
import com.invospec.offbeatmusic.player.EffectsPlugin
import com.invospec.offbeatmusic.player.OutputPlugin
import com.invospec.offbeatmusic.player.ScreenPlugin
import com.invospec.offbeatmusic.player.SourceCheckPlugin
import com.invospec.offbeatmusic.player.WaveformPlugin
import com.ryanheise.audioservice.AudioServiceActivity
import com.ryanheise.audioservice.AudioServicePlugin
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.FlutterEngineCache

// AudioServiceActivity (WI-024, ADR-006): the activity and the background
// audio service share audio_service's cached engine. A plain FlutterActivity
// would make audio_service start a second engine (and run main() twice).
class MainActivity : AudioServiceActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        // BUG-004: the engine outlives the activity while the audio service
        // runs (e.g. after Back). Flutter sends an engine whose Dart side is
        // already running no route from a new activity's intent, so the
        // deep link is pushed here, as Flutter does itself in onNewIntent().
        val engineWasRunning =
            FlutterEngineCache.getInstance().contains(AudioServicePlugin.getFlutterEngineId())
        super.onCreate(savedInstanceState)
        if (engineWasRunning && savedInstanceState == null) {
            deepLink(intent)?.let { flutterEngine?.navigationChannel?.pushRouteInformation(it) }
        }
        // BUG-016: Android 12+'s own exit animation fades the splash's mark
        // out first and only then reveals the app, so a plain dark screen
        // showed between the splash and S-01 Launch. Flutter holds the
        // window's first draw until S-01 has been drawn, so when the splash
        // is handed over S-01 is already beneath it: fade the splash out
        // over it (motion-micro, 120 ms; the system's animator scale
        // applies) and remove it.
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            splashScreen.setOnExitAnimationListener { splash ->
                splash.animate()
                    .alpha(0f)
                    .setDuration(SPLASH_FADE_MS)
                    .withEndAction { splash.remove() }
                    .start()
            }
        }
    }

    // BUG-004: on a cold start audio_service creates its engine with this
    // initial route and otherwise falls back to the intent's path only,
    // which is empty for offbeat://now-playing ("now-playing" is the host).
    // The router reads the whole URI (lib/app/routes/deep_links.dart).
    override fun getInitialRoute(): String? = deepLink(intent) ?: super.getInitialRoute()

    // WI-037: tapping the media notification brings the app back with
    // audio_service's NOTIFICATION_CLICK intent (no data). The activity is
    // singleTop, so a running one gets it here; Flutter pushes only links
    // with data itself, so the click is pushed as offbeat://now-playing.
    //
    // BUG-013: when Android ended the process with the task still in
    // Recents, a widget tap recreates this activity from the task's saved
    // state (a new engine, started with the task's first intent) and then
    // hands the link here, before Dart has built the router: Flutter's own
    // push is lost. Such a link is kept and pushed once the first frame
    // shows (onFlutterUiDisplayed); the router then follows it after S-01
    // Launch (lib/app/routes/deep_links.dart).
    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        val link = deepLink(intent) ?: return
        if (!flutterUiDisplayed) {
            linkBeforeFirstFrame = link
        } else if (intent.data == null) {
            flutterEngine?.navigationChannel?.pushRouteInformation(link)
        }
    }

    override fun onFlutterUiDisplayed() {
        super.onFlutterUiDisplayed()
        flutterUiDisplayed = true
        linkBeforeFirstFrame?.let {
            linkBeforeFirstFrame = null
            flutterEngine?.navigationChannel?.pushRouteInformation(it)
        }
    }

    // BUG-013: whether this activity's Flutter view has shown a frame yet
    // (it stays true in the background, so BUG-004's and WI-037's pushes
    // are unchanged), and a link that came in before it did.
    private var flutterUiDisplayed = false
    private var linkBeforeFirstFrame: String? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // Called again when the activity reattaches to the cached engine;
        // the registry ignores a second plugin of the same class.
        flutterEngine.plugins.add(MusicLibraryPlugin())
        flutterEngine.plugins.add(SourceCheckPlugin())
        flutterEngine.plugins.add(WaveformPlugin())
        // WI-044: the Output sheet's media volume and output switcher.
        flutterEngine.plugins.add(OutputPlugin())
        // WI-044: Car mode keeps the screen on.
        flutterEngine.plugins.add(ScreenPlugin())
        // WI-058: Bass boost, Wider stereo and the system's Mono audio.
        flutterEngine.plugins.add(EffectsPlugin())
        // WI-062: the file server a Cast receiver fetches the queue from.
        flutterEngine.plugins.add(CastServerPlugin())
    }

    /**
     * The app's own deep link in [intent] as a whole URI, or null. A tap on
     * the media notification (WI-037) counts as offbeat://now-playing.
     */
    private fun deepLink(intent: Intent?): String? {
        if (intent == null || !shouldHandleDeeplinking()) return null
        // Reopened from Recents: Android hands back the task's first intent;
        // an old link (or notification tap) is not followed again.
        if (intent.flags and Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY != 0) return null
        if (intent.action == NOTIFICATION_CLICK_ACTION) return NOW_PLAYING_LINK
        val data = intent.data ?: return null
        if (data.scheme != DEEP_LINK_SCHEME) return null
        return data.toString()
    }

    private companion object {
        // The scheme of the intent filter in AndroidManifest.xml (WI-027).
        const val DEEP_LINK_SCHEME = "offbeat"

        // Now Playing's link (lib/app/routes/deep_links.dart).
        const val NOW_PLAYING_LINK = "offbeat://now-playing"

        // audio_service's AudioService.NOTIFICATION_CLICK_ACTION (the class
        // itself cannot be named here: its MediaBrowserServiceCompat
        // supertype is not on this module's classpath).
        const val NOTIFICATION_CLICK_ACTION = "com.ryanheise.audioservice.NOTIFICATION_CLICK"

        // BUG-016: the splash's fade over S-01 (design-direction.md §6,
        // motion-micro).
        const val SPLASH_FADE_MS = 120L
    }
}
