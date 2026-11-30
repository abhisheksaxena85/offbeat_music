package com.example.library_access_spike

// WI-019 spike (throwaway): the smallest method channel that proves ADR-005
// on Android. Permission, a MediaStore.Audio query (first N rows) and one
// embedded artwork through MediaMetadataRetriever. No error recovery beyond
// returning the error to Dart; WI-022 builds the real scanner.

import android.Manifest
import android.content.ContentUris
import android.content.pm.PackageManager
import android.media.MediaMetadataRetriever
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import android.provider.MediaStore
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.Executors

class MainActivity : FlutterActivity() {
    private val worker = Executors.newSingleThreadExecutor()
    private val mainThread = Handler(Looper.getMainLooper())
    private var pendingAccess: MethodChannel.Result? = null

    private val audioPermission: String
        get() = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            Manifest.permission.READ_MEDIA_AUDIO
        } else {
            Manifest.permission.READ_EXTERNAL_STORAGE
        }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "platformInfo" -> result.success(
                        mapOf(
                            "os" to "Android ${Build.VERSION.RELEASE} (API ${Build.VERSION.SDK_INT})",
                            "device" to "${Build.MANUFACTURER} ${Build.MODEL}",
                            "permission" to audioPermission,
                        ),
                    )
                    "requestAccess" -> requestAccess(result)
                    "queryTracks" -> {
                        val limit = call.argument<Int>("limit") ?: 50
                        onWorker(result) { queryTracks(limit) }
                    }
                    "artwork" -> {
                        val id = call.argument<Number>("id")!!.toLong()
                        onWorker(result) { artwork(id) }
                    }
                    else -> result.notImplemented()
                }
            }
    }

    override fun onDestroy() {
        worker.shutdown()
        super.onDestroy()
    }

    private fun requestAccess(result: MethodChannel.Result) {
        if (checkSelfPermission(audioPermission) == PackageManager.PERMISSION_GRANTED) {
            result.success(true)
            return
        }
        if (pendingAccess != null) {
            result.error("busy", "A permission request is already showing", null)
            return
        }
        pendingAccess = result
        requestPermissions(arrayOf(audioPermission), PERMISSION_REQUEST)
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode != PERMISSION_REQUEST) return
        val granted = grantResults.isNotEmpty() &&
            grantResults[0] == PackageManager.PERMISSION_GRANTED
        pendingAccess?.success(granted)
        pendingAccess = null
    }

    /** Runs [work] off the main thread and answers on the main thread. */
    private fun onWorker(result: MethodChannel.Result, work: () -> Any?) {
        worker.execute {
            try {
                val value = work()
                mainThread.post { result.success(value) }
            } catch (e: Exception) {
                mainThread.post { result.error(e.javaClass.simpleName, e.message, null) }
            }
        }
    }

    private fun queryTracks(limit: Int): Map<String, Any?> {
        val collection = MediaStore.Audio.Media.EXTERNAL_CONTENT_URI
        val projection = arrayOf(
            MediaStore.Audio.Media._ID,
            MediaStore.Audio.Media.TITLE,
            MediaStore.Audio.Media.ARTIST,
            MediaStore.Audio.Media.ALBUM,
            MediaStore.Audio.Media.DURATION,
        )
        val started = SystemClock.elapsedRealtimeNanos()
        val tracks = mutableListOf<Map<String, Any?>>()
        var total = 0
        contentResolver.query(
            collection,
            projection,
            "${MediaStore.Audio.Media.IS_MUSIC} != 0",
            null,
            "${MediaStore.Audio.Media.TITLE} COLLATE NOCASE ASC",
        )?.use { cursor ->
            total = cursor.count
            val idCol = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media._ID)
            val titleCol = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media.TITLE)
            val artistCol = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media.ARTIST)
            val albumCol = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media.ALBUM)
            val durationCol = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media.DURATION)
            while (tracks.size < limit && cursor.moveToNext()) {
                val id = cursor.getLong(idCol)
                tracks.add(
                    mapOf(
                        "id" to id,
                        "title" to cursor.getString(titleCol),
                        "artist" to cursor.getString(artistCol),
                        "album" to cursor.getString(albumCol),
                        "durationMs" to cursor.getLong(durationCol),
                        "uri" to ContentUris.withAppendedId(collection, id).toString(),
                    ),
                )
            }
        }
        val elapsedMs = (SystemClock.elapsedRealtimeNanos() - started) / 1_000_000.0
        return mapOf("total" to total, "elapsedMs" to elapsedMs, "tracks" to tracks)
    }

    private fun artwork(id: Long): Map<String, Any?> {
        val uri = ContentUris.withAppendedId(MediaStore.Audio.Media.EXTERNAL_CONTENT_URI, id)
        val started = SystemClock.elapsedRealtimeNanos()
        val retriever = MediaMetadataRetriever()
        val bytes = try {
            retriever.setDataSource(this, uri)
            retriever.embeddedPicture
        } finally {
            retriever.release()
        }
        val elapsedMs = (SystemClock.elapsedRealtimeNanos() - started) / 1_000_000.0
        return mapOf("bytes" to bytes, "elapsedMs" to elapsedMs)
    }

    private companion object {
        const val CHANNEL = "offbeat.spike/library"
        const val PERMISSION_REQUEST = 4019
    }
}
