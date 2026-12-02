package com.example.offbeat_music.player

// WI-044 (S-40 Car mode): keeps the screen on while Car mode is open. The
// protocol is documented on `ChannelScreenAwake` (Dart).

import android.app.Activity
import android.view.WindowManager
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * Channel `offbeat/screen`; added to the engine by `MainActivity`. Sets or
 * clears `FLAG_KEEP_SCREEN_ON` on the activity's window: the flag lasts only
 * while the window is shown, so no wake lock or permission is needed.
 */
class ScreenPlugin : FlutterPlugin, ActivityAware, MethodChannel.MethodCallHandler {

    private var channel: MethodChannel? = null
    private var activity: Activity? = null

    /** What Dart asked last; set again on an activity that reattaches. */
    private var keepOn = false

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel = MethodChannel(binding.binaryMessenger, CHANNEL).also {
            it.setMethodCallHandler(this)
        }
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel?.setMethodCallHandler(null)
        channel = null
    }

    override fun onAttachedToActivity(binding: ActivityPluginBinding) {
        activity = binding.activity
        apply()
    }

    override fun onDetachedFromActivityForConfigChanges() {
        activity = null
    }

    override fun onReattachedToActivityForConfigChanges(binding: ActivityPluginBinding) {
        activity = binding.activity
        apply()
    }

    override fun onDetachedFromActivity() {
        activity = null
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "keepOn" -> {
                val on = call.argument<Boolean>("on")
                if (on == null) {
                    result.error("badArguments", "keepOn needs on", null)
                } else {
                    keepOn = on
                    apply()
                    result.success(activity != null)
                }
            }
            else -> result.notImplemented()
        }
    }

    private fun apply() {
        val window = activity?.window ?: return
        if (keepOn) {
            window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
        } else {
            window.clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
        }
    }

    companion object {
        const val CHANNEL = "offbeat/screen"
    }
}
