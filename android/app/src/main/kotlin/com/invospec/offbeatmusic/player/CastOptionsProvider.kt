package com.invospec.offbeatmusic.player

import android.content.Context
import com.google.android.gms.cast.CastMediaControlIntent
import com.google.android.gms.cast.framework.CastOptions
import com.google.android.gms.cast.framework.OptionsProvider
import com.google.android.gms.cast.framework.SessionProvider
import com.google.android.gms.cast.framework.media.CastMediaOptions

// WI-062 (ADR-013): Google Cast's options, named in the manifest. The Cast
// SDK asks for them whenever it starts, also before Dart has run (the
// plugin's own provider would fail then: its options are set from Dart).
class CastOptionsProvider : OptionsProvider {
    override fun getCastOptions(context: Context): CastOptions {
        // audio_service's notification and media session show what the
        // receiver plays (the hand-over, WI-062), so Cast adds neither.
        val media = CastMediaOptions.Builder()
            .setNotificationOptions(null)
            .setMediaSessionEnabled(false)
            .build()
        return CastOptions.Builder()
            // Google's Default Media Receiver: plays MP3, AAC, FLAC,
            // Ogg/Opus and WAV with no receiver app of ours.
            .setReceiverApplicationId(
                CastMediaControlIntent.DEFAULT_MEDIA_RECEIVER_APPLICATION_ID,
            )
            .setCastMediaOptions(media)
            // The phone's file server lives only as long as the app's
            // session, so a session is never picked up again after a restart.
            .setResumeSavedSession(false)
            .setStopReceiverApplicationWhenEndingSession(true)
            .build()
    }

    override fun getAdditionalSessionProviders(context: Context): List<SessionProvider>? = null
}
