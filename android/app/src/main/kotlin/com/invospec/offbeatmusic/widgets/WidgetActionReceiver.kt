package com.invospec.offbeatmusic.widgets

import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.view.KeyEvent

/**
 * The widgets' play / pause, next and previous (WI-050). While the app's
 * audio runs, each becomes a media-button event for audio_service's media
 * session, through its MediaButtonReceiver, as the media notification's
 * buttons do: play / pause follows what really plays, next and previous
 * skip; the app's screen may be closed.
 *
 * When the app's process has ended since the widget was drawn, the session
 * is gone, and a media button would start audio_service's service without
 * the app (no handler to answer, and no foreground start): the button is
 * dropped and the widgets are redrawn as the app last left them, paused,
 * their buttons opening Now Playing (WI-025 restores the session there).
 */
class WidgetActionReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val keyCode = when (intent.action) {
            PLAY_PAUSE -> KeyEvent.KEYCODE_MEDIA_PLAY_PAUSE
            NEXT -> KeyEvent.KEYCODE_MEDIA_NEXT
            PREVIOUS -> KeyEvent.KEYCODE_MEDIA_PREVIOUS
            else -> return
        }
        if (!WidgetState.sessionAlive()) {
            OffbeatWidgets.redrawAll(context)
            return
        }
        context.sendBroadcast(
            Intent(Intent.ACTION_MEDIA_BUTTON)
                .setComponent(ComponentName(context, MEDIA_BUTTON_RECEIVER))
                .putExtra(Intent.EXTRA_KEY_EVENT, KeyEvent(KeyEvent.ACTION_DOWN, keyCode)),
        )
    }

    companion object {
        const val PLAY_PAUSE = "com.invospec.offbeatmusic.widgets.PLAY_PAUSE"
        const val NEXT = "com.invospec.offbeatmusic.widgets.NEXT"
        const val PREVIOUS = "com.invospec.offbeatmusic.widgets.PREVIOUS"

        // audio_service's receiver (AndroidManifest.xml, WI-024).
        private const val MEDIA_BUTTON_RECEIVER = "com.ryanheise.audioservice.MediaButtonReceiver"

        fun pendingIntent(context: Context, action: String): PendingIntent =
            PendingIntent.getBroadcast(
                context,
                action.hashCode(),
                Intent(action).setComponent(ComponentName(context, WidgetActionReceiver::class.java)),
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
    }
}
