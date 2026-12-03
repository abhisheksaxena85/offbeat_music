package com.invospec.offbeatmusic.widgets

import android.content.Context
import android.graphics.Color
import android.os.Process
import com.ryanheise.audioservice.AudioServicePlugin
import io.flutter.embedding.engine.FlutterEngineCache

/** A song as the widgets show it (WI-050). [artwork] is a thumbnail path or empty. */
internal data class WidgetSong(val title: String, val artist: String, val artwork: String)

/**
 * What the home-screen widgets show (WI-050, S-71), read from what the app
 * wrote (lib/features/widgets/: HomeWidgetBridge, through the home_widget
 * package's "HomeWidgetPreferences"). The keys are WidgetKeys in
 * lib/features/widgets/domain/widget_snapshot.dart: change both together.
 *
 * [live]: the app's audio runs in this process now (its Flutter engine is
 * up and wrote these values). Otherwise the process ended since (killed,
 * or the phone restarted): nothing plays, so the song shows paused and the
 * buttons open the app instead of reaching a media session that is gone.
 */
internal class WidgetState(
    val song: WidgetSong?,
    val playing: Boolean,
    val live: Boolean,
    /** Thousandths (0-1000), or -1 when not shown. */
    val progress: Int,
    val accent: Int,
    val onAccent: Int,
    val studio: Boolean,
    val upNext: List<WidgetSong>,
) {
    companion object {
        private const val PREFERENCES = "HomeWidgetPreferences"

        fun read(context: Context): WidgetState {
            val prefs = context.getSharedPreferences(PREFERENCES, Context.MODE_PRIVATE)
            fun text(key: String) = prefs.getString(key, null) ?: ""
            fun color(key: String, fallback: Int) =
                runCatching { Color.parseColor(prefs.getString(key, null)) }.getOrDefault(fallback)
            // Dart ints arrive as Integer when they fit 32 bits, else Long.
            val all = prefs.all
            fun int(key: String, fallback: Int) = when (val value = all[key]) {
                is Int -> value
                is Long -> value.toInt()
                else -> fallback
            }

            val live = sessionAlive() &&
                int("offbeat_pid", -1) == Process.myPid()
            val song = if (prefs.getBoolean("offbeat_has_track", false)) {
                WidgetSong(text("offbeat_title"), text("offbeat_artist"), text("offbeat_artwork"))
            } else {
                null
            }
            val count = int("offbeat_up_next_count", 0).coerceIn(0, MAX_UP_NEXT)
            return WidgetState(
                song = song,
                playing = song != null && live && prefs.getBoolean("offbeat_playing", false),
                live = live,
                progress = int("offbeat_progress", -1),
                accent = color("offbeat_accent", BRASS),
                onAccent = color("offbeat_on_accent", ON_ACCENT),
                studio = prefs.getBoolean("offbeat_studio", false),
                upNext = (0 until count).map {
                    WidgetSong(
                        text("offbeat_up_next_${it}_title"),
                        text("offbeat_up_next_${it}_artist"),
                        text("offbeat_up_next_${it}_artwork"),
                    )
                },
            )
        }

        /**
         * Whether the app's Flutter engine (audio_service's cached one, which
         * runs the audio handler) is up in this process.
         */
        fun sessionAlive(): Boolean =
            FlutterEngineCache.getInstance().contains(AudioServicePlugin.getFlutterEngineId())

        const val MAX_UP_NEXT = 3

        // The fallback palette (AccentPalette.fallback, lib/design/accent/).
        private val BRASS = Color.parseColor("#F2C14E")
        private val ON_ACCENT = Color.parseColor("#1B1505")
    }
}
