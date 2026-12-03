package com.invospec.offbeatmusic.library

// WI-022 (ADR-005): the app's own plugin for the phone's music library.
// Thin by design: it answers plain values; choosing what to read, mapping,
// batching and storage happen in Dart (`MediaStoreMusicSource`,
// `LibraryScanner`). The protocol is documented on `MediaStoreMusicSource`.
// Read only: nothing here writes audio files (ADR-005).

import android.Manifest
import android.content.ActivityNotFoundException
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.PluginRegistry
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors
import java.util.concurrent.RejectedExecutionException

/** Channel `offbeat/music_library`; added to the engine by `MainActivity`. */
class MusicLibraryPlugin :
    FlutterPlugin,
    ActivityAware,
    MethodChannel.MethodCallHandler,
    PluginRegistry.RequestPermissionsResultListener {

    private var channel: MethodChannel? = null
    private var context: Context? = null
    private var reader: MediaStoreReader? = null

    // One worker: queries run one after another, never on the main thread.
    private var worker: ExecutorService? = null
    private val mainThread = Handler(Looper.getMainLooper())

    private var activityBinding: ActivityPluginBinding? = null

    // Every requestAccess call made while the system dialog is up gets the
    // same answer.
    private val pendingAccess = mutableListOf<MethodChannel.Result>()
    private var dialogShowing = false

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        context = binding.applicationContext
        reader = MediaStoreReader(binding.applicationContext)
        worker = Executors.newSingleThreadExecutor()
        channel = MethodChannel(binding.binaryMessenger, CHANNEL).also {
            it.setMethodCallHandler(this)
        }
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel?.setMethodCallHandler(null)
        channel = null
        worker?.shutdownNow()
        worker = null
        reader = null
        context = null
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "checkAccess" -> result.success(accessName())
            "requestAccess" -> requestAccess(result)
            "openSettings" -> openSettings(result)
            "listItems" -> {
                val maxSdk = call.argument<Int>("maxSdk")
                onWorker(result) { it.listItems(maxSdk) }
            }
            "readItems" -> {
                val ids = call.argument<LongArray>("ids")
                val maxSdk = call.argument<Int>("maxSdk")
                if (ids == null) {
                    result.error("badArguments", "readItems needs ids", null)
                } else {
                    onWorker(result) { it.readItems(ids, maxSdk) }
                }
            }
            "readFiles" -> {
                val ids = call.argument<LongArray>("ids")
                val genre = call.argument<LongArray>("genre")
                val year = call.argument<LongArray>("year")
                val groups = call.argument<LongArray>("artworkGroups")
                val sizes = call.argument<IntArray>("sizes")
                // WI-042: the ids whose ReplayGain tags are wanted (absent: none).
                val gain = call.argument<LongArray>("gain") ?: LongArray(0)
                // WI-057: the ids of WAV files, read for their RIFF tags (absent: none).
                val wav = call.argument<LongArray>("wav") ?: LongArray(0)
                if (ids == null || genre == null || year == null || groups == null ||
                    sizes == null || groups.size != ids.size || sizes.any { it <= 0 }
                ) {
                    result.error(
                        "badArguments",
                        "readFiles needs ids, genre, year, artworkGroups, sizes",
                        null,
                    )
                } else {
                    val genreIds = genre.toHashSet()
                    val yearIds = year.toHashSet()
                    val gainIds = gain.toHashSet()
                    val wavIds = wav.toHashSet()
                    onWorker(result) {
                        it.readFiles(ids, genreIds, yearIds, gainIds, wavIds, groups, sizes)
                    }
                }
            }
            "readLyrics" -> {
                val id = call.argument<Number>("id")?.toLong()
                if (id == null) {
                    result.error("badArguments", "readLyrics needs id", null)
                } else {
                    onWorker(result) { it.readLyrics(id) }
                }
            }
            else -> result.notImplemented()
        }
    }

    // --- Permission -------------------------------------------------------

    private fun isGranted(): Boolean =
        context?.checkSelfPermission(audioPermission) == PackageManager.PERMISSION_GRANTED

    private fun accessName(): String = if (isGranted()) GRANTED else DENIED

    private fun requestAccess(result: MethodChannel.Result) {
        if (isGranted()) {
            result.success(GRANTED)
            return
        }
        val activity = activityBinding?.activity
        if (activity == null) {
            // No screen to show the dialog on: report what is.
            result.success(accessName())
            return
        }
        pendingAccess.add(result)
        if (dialogShowing) return
        dialogShowing = true
        activity.requestPermissions(arrayOf(audioPermission), PERMISSION_REQUEST)
    }

    // WI-026: S-03's denied state. Opens the app's page in the phone's
    // settings (Permissions → Music and audio); answers true when it opened.
    private fun openSettings(result: MethodChannel.Result) {
        val ctx = activityBinding?.activity ?: context
        if (ctx == null) {
            result.success(false)
            return
        }
        val intent = Intent(
            Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
            android.net.Uri.fromParts("package", ctx.packageName, null),
        )
        if (activityBinding == null) intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        try {
            ctx.startActivity(intent)
            result.success(true)
        } catch (e: ActivityNotFoundException) {
            result.success(false)
        }
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ): Boolean {
        if (requestCode != PERMISSION_REQUEST) return false
        // Read the permission again rather than trusting grantResults: it is
        // empty when the request was interrupted.
        answerPendingAccess()
        return true
    }

    private fun answerPendingAccess() {
        dialogShowing = false
        val answer = accessName()
        val waiting = pendingAccess.toList()
        pendingAccess.clear()
        waiting.forEach { it.success(answer) }
    }

    // --- Activity ---------------------------------------------------------

    override fun onAttachedToActivity(binding: ActivityPluginBinding) {
        activityBinding = binding
        binding.addRequestPermissionsResultListener(this)
    }

    override fun onDetachedFromActivityForConfigChanges() {
        // The dialog's answer goes to the recreated activity, which is
        // attached again below; pending requests keep waiting for it.
        activityBinding?.removeRequestPermissionsResultListener(this)
        activityBinding = null
    }

    override fun onReattachedToActivityForConfigChanges(binding: ActivityPluginBinding) {
        onAttachedToActivity(binding)
    }

    override fun onDetachedFromActivity() {
        activityBinding?.removeRequestPermissionsResultListener(this)
        activityBinding = null
        if (pendingAccess.isNotEmpty()) answerPendingAccess()
    }

    // --- Worker -----------------------------------------------------------

    /** Runs [work] on the worker and answers on the main thread. */
    private fun onWorker(result: MethodChannel.Result, work: (MediaStoreReader) -> Any?) {
        val executor = worker
        val mediaStore = reader
        if (executor == null || mediaStore == null) {
            result.error(QUERY_FAILED, "The music library plugin is detached", null)
            return
        }
        try {
            executor.execute {
                try {
                    val value = work(mediaStore)
                    mainThread.post { result.success(value) }
                } catch (e: SecurityException) {
                    mainThread.post { result.error(NO_ACCESS, e.message, null) }
                } catch (e: Exception) {
                    val message = "${e.javaClass.simpleName}: ${e.message}"
                    mainThread.post { result.error(QUERY_FAILED, message, null) }
                }
            }
        } catch (e: RejectedExecutionException) {
            result.error(QUERY_FAILED, "The music library plugin is shutting down", null)
        }
    }

    private companion object {
        const val CHANNEL = "offbeat/music_library"
        const val PERMISSION_REQUEST = 4022
        const val GRANTED = "granted"
        const val DENIED = "denied"
        const val NO_ACCESS = "noAccess"
        const val QUERY_FAILED = "queryFailed"

        /** `READ_MEDIA_AUDIO` on API 33+, `READ_EXTERNAL_STORAGE` on 24–32. */
        val audioPermission: String
            get() = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                Manifest.permission.READ_MEDIA_AUDIO
            } else {
                Manifest.permission.READ_EXTERNAL_STORAGE
            }
    }
}
