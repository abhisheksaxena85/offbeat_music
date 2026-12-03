package com.invospec.offbeatmusic.player

// WI-044 (S-37 Output): the phone's media volume for the Output sheet's
// slider (session 1) and Android's output switcher for "Choose another
// device" (session 2). The protocols are documented on
// `ChannelOutputVolume` and `ChannelOutputSwitcher` (Dart).

import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.Context
import android.content.Intent
import android.content.pm.ApplicationInfo
import android.database.ContentObserver
import android.media.AudioManager
import android.media.MediaRouter2
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import android.util.Log
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * Channel `offbeat/output` and events `offbeat/output_volume`; added to the
 * engine by `MainActivity`.
 */
class OutputPlugin :
    FlutterPlugin,
    ActivityAware,
    MethodChannel.MethodCallHandler,
    EventChannel.StreamHandler {

    private var channel: MethodChannel? = null
    private var events: EventChannel? = null
    private var audio: AudioManager? = null
    private var context: Context? = null
    private var observer: ContentObserver? = null
    private var activity: Activity? = null
    private val mainThread = Handler(Looper.getMainLooper())

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        context = binding.applicationContext
        audio = binding.applicationContext.getSystemService(Context.AUDIO_SERVICE) as AudioManager?
        channel = MethodChannel(binding.binaryMessenger, CHANNEL).also {
            it.setMethodCallHandler(this)
        }
        events = EventChannel(binding.binaryMessenger, EVENTS).also {
            it.setStreamHandler(this)
        }
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel?.setMethodCallHandler(null)
        channel = null
        events?.setStreamHandler(null)
        events = null
        stopObserving()
        audio = null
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
        val manager = audio
        when (call.method) {
            "volume" ->
                if (manager == null) {
                    result.error("detached", "the plugin is not attached", null)
                } else {
                    result.success(volumeOf(manager))
                }
            "setVolume" -> {
                val step = call.argument<Int>("step")
                if (step == null) {
                    result.error("badArguments", "setVolume needs step", null)
                } else if (manager == null) {
                    result.error("detached", "the plugin is not attached", null)
                } else {
                    try {
                        val max = manager.getStreamMaxVolume(AudioManager.STREAM_MUSIC)
                        manager.setStreamVolume(AudioManager.STREAM_MUSIC, step.coerceIn(0, max), 0)
                        result.success(volumeOf(manager))
                    } catch (e: SecurityException) {
                        result.error("refused", e.message, null)
                    }
                }
            }
            "showSwitcher" -> {
                val appContext = context
                if (appContext == null) {
                    result.error("detached", "the plugin is not attached", null)
                } else {
                    val path = showSwitcher(appContext)
                    // Which way opened, for device checks (WI-044).
                    Log.i(TAG, "output switcher: ${path ?: "none"} (API ${Build.VERSION.SDK_INT})")
                    if (path == null) {
                        result.error("unavailable", "no output switcher on this phone", null)
                    } else {
                        result.success(path)
                    }
                }
            }
            else -> result.notImplemented()
        }
    }

    override fun onListen(arguments: Any?, sink: EventChannel.EventSink) {
        val manager = audio
        val resolverContext = context
        if (manager == null || resolverContext == null) {
            sink.error("detached", "the plugin is not attached", null)
            return
        }
        stopObserving()
        var last = volumeOf(manager)
        sink.success(last)
        // Settings.System changes when any stream's volume does (the phone's
        // buttons, another app, this one); only music changes are sent.
        observer = object : ContentObserver(mainThread) {
            override fun onChange(selfChange: Boolean) {
                val now = volumeOf(manager)
                if (now != last) {
                    last = now
                    sink.success(now)
                }
            }
        }.also {
            resolverContext.contentResolver.registerContentObserver(
                Settings.System.CONTENT_URI,
                true,
                it,
            )
        }
    }

    override fun onCancel(arguments: Any?) = stopObserving()

    private fun stopObserving() {
        val current = observer ?: return
        context?.contentResolver?.unregisterContentObserver(current)
        observer = null
    }

    /**
     * Opens Android's output switcher for this app in the supported way for
     * the running version (owner guidance 2026-12-02), and answers which one
     * opened: `mediaRouter` (MediaRouter2, API 34+), `systemUi` (System UI's
     * media output dialog, API 31+), `settingsPanel` (Settings' media output
     * panel, API 30) or `bluetoothSettings` (the last fallback, every
     * version); null when none could be opened. The order follows
     * androidx.mediarouter's `SystemOutputSwitcherDialogController`.
     */
    private fun showSwitcher(appContext: Context): String? {
        val sdk = Build.VERSION.SDK_INT
        if (sdk >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE &&
            MediaRouter2.getInstance(appContext).showSystemOutputSwitcher()
        ) {
            return PATH_MEDIA_ROUTER
        }
        if (sdk >= Build.VERSION_CODES.S && showSystemUiDialog(appContext)) {
            return PATH_SYSTEM_UI
        }
        if (sdk >= Build.VERSION_CODES.R && start(appContext, settingsPanelIntent(appContext))) {
            return PATH_SETTINGS_PANEL
        }
        if (start(appContext, Intent(Settings.ACTION_BLUETOOTH_SETTINGS))) {
            return PATH_BLUETOOTH_SETTINGS
        }
        return null
    }

    /**
     * System UI's media output dialog (Android 12+): a broadcast to System
     * UI's receiver, sent only when a system app has it (a phone whose
     * System UI lacks it, or that this app cannot see, falls through).
     */
    private fun showSystemUiDialog(appContext: Context): Boolean {
        val intent = Intent(SYSTEM_UI_ACTION)
            .setPackage(SYSTEM_UI_PACKAGE)
            .putExtra(SYSTEM_UI_EXTRA_PACKAGE, appContext.packageName)
        val receivers = appContext.packageManager.queryBroadcastReceivers(intent, 0)
        val bySystem = receivers.any { info ->
            val flags = info.activityInfo?.applicationInfo?.flags ?: 0
            flags and (ApplicationInfo.FLAG_SYSTEM or ApplicationInfo.FLAG_UPDATED_SYSTEM_APP) != 0
        }
        if (!bySystem) return false
        appContext.sendBroadcast(intent)
        return true
    }

    /** Settings' media output panel (Android 11) for this app. */
    private fun settingsPanelIntent(appContext: Context): Intent =
        Intent(SETTINGS_PANEL_ACTION).putExtra(SETTINGS_PANEL_EXTRA_PACKAGE, appContext.packageName)

    /**
     * Starts [intent] from the activity when there is one (else as a new
     * task); false when no app on the phone takes it.
     */
    private fun start(appContext: Context, intent: Intent): Boolean {
        val from = activity
        return try {
            if (from != null) {
                from.startActivity(intent)
            } else {
                appContext.startActivity(intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
            }
            true
        } catch (e: ActivityNotFoundException) {
            false
        } catch (e: SecurityException) {
            false
        }
    }

    private fun volumeOf(manager: AudioManager): Map<String, Int> = mapOf(
        "step" to manager.getStreamVolume(AudioManager.STREAM_MUSIC),
        "max" to manager.getStreamMaxVolume(AudioManager.STREAM_MUSIC),
    )

    companion object {
        const val CHANNEL = "offbeat/output"
        const val EVENTS = "offbeat/output_volume"

        const val TAG = "OffbeatOutput"

        const val PATH_MEDIA_ROUTER = "mediaRouter"
        const val PATH_SYSTEM_UI = "systemUi"
        const val PATH_SETTINGS_PANEL = "settingsPanel"
        const val PATH_BLUETOOTH_SETTINGS = "bluetoothSettings"

        // System UI's MediaOutputDialogReceiver (Android 12+).
        const val SYSTEM_UI_PACKAGE = "com.android.systemui"
        const val SYSTEM_UI_ACTION = "com.android.systemui.action.LAUNCH_MEDIA_OUTPUT_DIALOG"
        const val SYSTEM_UI_EXTRA_PACKAGE = "package_name"

        // Settings' media output panel (Android 11).
        const val SETTINGS_PANEL_ACTION = "com.android.settings.panel.action.MEDIA_OUTPUT"
        const val SETTINGS_PANEL_EXTRA_PACKAGE = "com.android.settings.panel.extra.PACKAGE_NAME"
    }
}
