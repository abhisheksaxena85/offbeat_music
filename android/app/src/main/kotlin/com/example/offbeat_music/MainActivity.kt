package com.example.offbeat_music

import android.content.Intent
import android.os.Bundle
import com.example.offbeat_music.library.MusicLibraryPlugin
import com.example.offbeat_music.player.SourceCheckPlugin
import com.example.offbeat_music.player.WaveformPlugin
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
    }

    // BUG-004: on a cold start audio_service creates its engine with this
    // initial route and otherwise falls back to the intent's path only,
    // which is empty for offbeat://now-playing ("now-playing" is the host).
    // The router reads the whole URI (lib/app/routes/deep_links.dart).
    override fun getInitialRoute(): String? = deepLink(intent) ?: super.getInitialRoute()

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // Called again when the activity reattaches to the cached engine;
        // the registry ignores a second plugin of the same class.
        flutterEngine.plugins.add(MusicLibraryPlugin())
        flutterEngine.plugins.add(SourceCheckPlugin())
        flutterEngine.plugins.add(WaveformPlugin())
    }

    /** The app's own deep link in [intent] as a whole URI, or null. */
    private fun deepLink(intent: Intent?): String? {
        val data = intent?.data ?: return null
        if (data.scheme != DEEP_LINK_SCHEME || !shouldHandleDeeplinking()) return null
        // Reopened from Recents: Android hands back the task's first intent;
        // an old link is not followed again.
        if (intent.flags and Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY != 0) return null
        return data.toString()
    }

    private companion object {
        // The scheme of the intent filter in AndroidManifest.xml (WI-027).
        const val DEEP_LINK_SCHEME = "offbeat"
    }
}
