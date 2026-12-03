package com.invospec.offbeatmusic.player

// WI-058 (ADR-011): Bass boost and Wider stereo on the players' audio
// sessions (Android's BassBoost and Virtualizer), and the system's Mono
// audio state for S-51. The protocol is documented on `ChannelDeviceEffects`
// and `ChannelSystemMono` (Dart).

import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.Context
import android.content.Intent
import android.media.AudioManager
import android.media.audiofx.AudioEffect
import android.media.audiofx.BassBoost
import android.media.audiofx.Virtualizer
import android.provider.Settings
import android.util.Log
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.util.UUID

/**
 * Channel `offbeat/effects`; added to the engine by `MainActivity`.
 *
 * Effects are made per audio session (each just_audio player has its own),
 * on first use, and released when Dart says the session is gone or the
 * engine goes away. `Virtualizer` is deprecated since API 35 but still works
 * where the phone has it (ADR-011); an effect that cannot be made reads as
 * not available, and Dart hides its switch.
 */
class EffectsPlugin : FlutterPlugin, ActivityAware, MethodChannel.MethodCallHandler {

    private var channel: MethodChannel? = null
    private var context: Context? = null
    private var activity: Activity? = null

    /** The effects made on each session id. */
    private val sessions = HashMap<Int, SessionEffects>()

    /** What [available] found, read once per process. */
    private var availability: Map<String, Boolean>? = null

    private class SessionEffects {
        var bassBoost: BassBoost? = null
        var virtualizer: AudioEffect? = null
    }

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        context = binding.applicationContext
        channel = MethodChannel(binding.binaryMessenger, CHANNEL).also {
            it.setMethodCallHandler(this)
        }
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel?.setMethodCallHandler(null)
        channel = null
        for (id in sessions.keys.toList()) release(id)
        context = null
    }

    override fun onAttachedToActivity(binding: ActivityPluginBinding) {
        activity = binding.activity
    }

    override fun onDetachedFromActivityForConfigChanges() {
        activity = null
    }

    override fun onReattachedToActivityForConfigChanges(binding: ActivityPluginBinding) {
        activity = binding.activity
    }

    override fun onDetachedFromActivity() {
        activity = null
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "available" -> result.success(available())
            "apply" -> {
                val session = call.argument<Int>("session")
                val bass = call.argument<Int>(BASS_BOOST)
                val wide = call.argument<Int>(WIDER_STEREO)
                if (session == null || session <= 0 || bass == null || wide == null ||
                    bass !in 0..MAX_STRENGTH || wide !in 0..MAX_STRENGTH
                ) {
                    result.error("badArguments", "apply needs session, bassBoost, widerStereo", null)
                } else {
                    apply(session, bass, wide)
                    result.success(state(session))
                }
            }
            "release" -> {
                val session = call.argument<Int>("session")
                if (session == null) {
                    result.error("badArguments", "release needs session", null)
                } else {
                    release(session)
                    result.success(null)
                }
            }
            "state" -> {
                val session = call.argument<Int>("session")
                if (session == null) {
                    result.error("badArguments", "state needs session", null)
                } else {
                    result.success(state(session))
                }
            }
            "monoAudio" -> result.success(monoAudio())
            "openAccessibilitySettings" -> result.success(openAccessibilitySettings())
            else -> result.notImplemented()
        }
    }

    /**
     * Whether each effect is listed by the phone and, made on a fresh
     * session, takes a strength (`getStrengthSupported`).
     */
    private fun available(): Map<String, Boolean> {
        availability?.let { return it }
        val types = try {
            AudioEffect.queryEffects()?.map { it.type }?.toSet() ?: emptySet()
        } catch (e: RuntimeException) {
            Log.w(TAG, "queryEffects failed", e)
            emptySet<UUID>()
        }
        val audio = context?.getSystemService(Context.AUDIO_SERVICE) as AudioManager?
        val probeSession = audio?.generateAudioSessionId() ?: AudioManager.ERROR
        fun probe(type: UUID, make: (Int) -> AudioEffect, supported: (AudioEffect) -> Boolean): Boolean {
            if (type !in types || probeSession <= 0) return false
            var effect: AudioEffect? = null
            return try {
                effect = make(probeSession)
                supported(effect)
            } catch (e: Exception) {
                Log.w(TAG, "Effect $type cannot be made", e)
                false
            } finally {
                effect?.release()
            }
        }
        val found = mapOf(
            BASS_BOOST to probe(
                AudioEffect.EFFECT_TYPE_BASS_BOOST,
                { BassBoost(PRIORITY, it) },
                { (it as BassBoost).strengthSupported },
            ),
            WIDER_STEREO to probe(
                AudioEffect.EFFECT_TYPE_VIRTUALIZER,
                ::makeVirtualizer,
                ::virtualizerStrengthSupported,
            ),
        )
        availability = found
        return found
    }

    /**
     * Sets both effects on [session]: a strength above 0 makes the effect
     * (once), sets the strength and turns it on; 0 turns it off and releases
     * it. An effect that cannot be made is left off (logged).
     */
    private fun apply(session: Int, bassStrength: Int, wideStrength: Int) {
        val effects = sessions.getOrPut(session) { SessionEffects() }
        if (bassStrength > 0) {
            try {
                val bass = effects.bassBoost ?: BassBoost(PRIORITY, session).also {
                    effects.bassBoost = it
                }
                bass.setStrength(bassStrength.toShort())
                bass.setEnabled(true)
            } catch (e: Exception) {
                Log.w(TAG, "Bass boost not applied on session $session", e)
                effects.bassBoost?.release()
                effects.bassBoost = null
            }
        } else {
            effects.bassBoost?.release()
            effects.bassBoost = null
        }
        if (wideStrength > 0) {
            try {
                val wide = effects.virtualizer ?: makeVirtualizer(session).also {
                    effects.virtualizer = it
                }
                setVirtualizerStrength(wide, wideStrength)
                wide.setEnabled(true)
            } catch (e: Exception) {
                Log.w(TAG, "Wider stereo not applied on session $session", e)
                effects.virtualizer?.release()
                effects.virtualizer = null
            }
        } else {
            effects.virtualizer?.release()
            effects.virtualizer = null
        }
        if (effects.bassBoost == null && effects.virtualizer == null) sessions.remove(session)
        Log.d(TAG, "session $session: ${state(session)}")
    }

    private fun release(session: Int) {
        val effects = sessions.remove(session) ?: return
        effects.bassBoost?.release()
        effects.virtualizer?.release()
    }

    /**
     * What [session] has now (also the debug readback of WI-058 AC2): for
     * each effect, whether it is made, on, and in control, and its strength.
     */
    private fun state(session: Int): Map<String, Any?> {
        val effects = sessions[session]
        fun describe(effect: AudioEffect?, strength: () -> Int): Map<String, Any?>? =
            effect?.let {
                try {
                    mapOf(
                        "enabled" to it.enabled,
                        "hasControl" to it.hasControl(),
                        "strength" to strength(),
                    )
                } catch (e: RuntimeException) {
                    null
                }
            }
        return mapOf(
            BASS_BOOST to describe(effects?.bassBoost) {
                effects?.bassBoost?.roundedStrength?.toInt() ?: 0
            },
            WIDER_STEREO to describe(effects?.virtualizer) {
                effects?.virtualizer?.let(::virtualizerStrength) ?: 0
            },
        )
    }

    // Virtualizer is deprecated since API 35 (ADR-011); kept in these four
    // helpers so the warning is silenced in one place.

    @Suppress("DEPRECATION")
    private fun makeVirtualizer(session: Int): AudioEffect = Virtualizer(PRIORITY, session)

    @Suppress("DEPRECATION")
    private fun virtualizerStrengthSupported(effect: AudioEffect): Boolean =
        (effect as Virtualizer).strengthSupported

    @Suppress("DEPRECATION")
    private fun setVirtualizerStrength(effect: AudioEffect, strength: Int) {
        (effect as Virtualizer).setStrength(strength.toShort())
    }

    @Suppress("DEPRECATION")
    private fun virtualizerStrength(effect: AudioEffect): Int =
        (effect as Virtualizer).roundedStrength.toInt()

    /**
     * The system's Mono audio (Accessibility), or null when the phone does
     * not let apps read it.
     */
    private fun monoAudio(): Boolean? {
        val resolver = context?.contentResolver ?: return null
        return try {
            Settings.System.getInt(resolver, MASTER_MONO) != 0
        } catch (e: Settings.SettingNotFoundException) {
            false
        } catch (e: SecurityException) {
            Log.w(TAG, "Mono audio cannot be read", e)
            null
        }
    }

    /** Opens Accessibility settings, where Mono audio lives; false if none opened. */
    private fun openAccessibilitySettings(): Boolean {
        val intent = Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS)
        val from: Context = activity ?: context ?: return false
        if (activity == null) intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        return try {
            from.startActivity(intent)
            true
        } catch (e: ActivityNotFoundException) {
            Log.w(TAG, "No Accessibility settings to open", e)
            false
        }
    }

    companion object {
        const val CHANNEL = "offbeat/effects"
        private const val TAG = "OffbeatEffects"
        private const val BASS_BOOST = "bassBoost"
        private const val WIDER_STEREO = "widerStereo"
        private const val MAX_STRENGTH = 1000

        // Normal priority: a system effects app with a higher one may take
        // control; `state` reports it.
        private const val PRIORITY = 0

        // Settings.System.MASTER_MONO (hidden; the Accessibility switch).
        private const val MASTER_MONO = "master_mono"
    }
}
