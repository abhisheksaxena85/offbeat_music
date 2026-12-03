package com.invospec.offbeatmusic.player

// WI-024 (ADR-006, owner decision 2026-12-01, option A): tells the audio
// handler which queue items can be opened before they reach just_audio.
// just_audio 0.10.6 never finishes loading a playlist with a missing file
// after its first item, so missing files are left out up front. Read only.
// The protocol is documented on `ChannelSourceAvailability` (Dart).

import android.content.Context
import android.net.Uri
import android.os.Handler
import android.os.Looper
import android.provider.MediaStore
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors
import java.util.concurrent.RejectedExecutionException

/** Channel `offbeat/player_sources`; added to the engine by `MainActivity`. */
class SourceCheckPlugin : FlutterPlugin, MethodChannel.MethodCallHandler {

    private var channel: MethodChannel? = null
    private var context: Context? = null

    // One worker: checks run one after another, never on the main thread.
    private var worker: ExecutorService? = null
    private val mainThread = Handler(Looper.getMainLooper())

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        context = binding.applicationContext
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
        context = null
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "canOpen" -> {
                val uris = call.argument<List<String>>("uris")
                val resolverContext = context
                val executor = worker
                if (uris == null) {
                    result.error("badArguments", "canOpen needs uris", null)
                } else if (resolverContext == null || executor == null) {
                    result.error("detached", "the plugin is not attached", null)
                } else {
                    try {
                        executor.execute {
                            val answers = canOpenAll(resolverContext, uris)
                            mainThread.post { result.success(answers) }
                        }
                    } catch (e: RejectedExecutionException) {
                        result.error("detached", "the plugin is shutting down", null)
                    }
                }
            }
            else -> result.notImplemented()
        }
    }

    /**
     * One answer per URI, in order. MediaStore audio URIs
     * (`content://media/<volume>/audio/media/<id>`, how the library stores
     * tracks) are checked in bulk: one query per volume for their rows (in
     * pages of [PAGE]), then whether each row's file exists. Opening each
     * URI through the content resolver costs about 3.4 ms per track on the
     * API 30 emulator (3.4 s for 1000); a missing row is a deleted track. A
     * row without a file path, any other URI, and a volume whose query fails
     * are checked one by one with [canOpen].
     */
    private fun canOpenAll(context: Context, values: List<String>): List<Boolean> {
        val answers = BooleanArray(values.size)
        // Collection URI → (position in values, media id).
        val byCollection = LinkedHashMap<Uri, MutableList<Pair<Int, Long>>>()
        values.forEachIndexed { position, value ->
            val uri = try {
                Uri.parse(value)
            } catch (e: Exception) {
                null
            }
            val audio = uri?.let { mediaStoreAudio(it) }
            if (audio == null) {
                answers[position] = canOpen(context, value)
            } else {
                byCollection.getOrPut(audio.first) { mutableListOf() }
                    .add(position to audio.second)
            }
        }
        for ((collection, entries) in byCollection) {
            val paths = rowPaths(context, collection, entries.map { it.second }.distinct())
            for ((position, id) in entries) {
                answers[position] = when {
                    paths == null -> canOpen(context, values[position])
                    !paths.containsKey(id) -> false
                    else -> paths[id]?.let { File(it).exists() }
                        ?: canOpen(context, values[position])
                }
            }
        }
        return answers.toList()
    }

    /** The collection and id of a MediaStore audio item URI, else null. */
    private fun mediaStoreAudio(uri: Uri): Pair<Uri, Long>? {
        if (uri.scheme != "content" || uri.authority != MediaStore.AUTHORITY) return null
        val segments = uri.pathSegments
        if (segments.size != 4 || segments[1] != "audio" || segments[2] != "media") return null
        val id = segments[3].toLongOrNull() ?: return null
        return MediaStore.Audio.Media.getContentUri(segments[0]) to id
    }

    /**
     * File path (null when the row has none) of each id that has a row in
     * [collection]; null when the query fails.
     */
    @Suppress("DEPRECATION") // DATA: read only, as MediaStoreReader does.
    private fun rowPaths(context: Context, collection: Uri, ids: List<Long>): Map<Long, String?>? =
        try {
            val paths = HashMap<Long, String?>(ids.size)
            for (page in ids.chunked(PAGE)) {
                context.contentResolver.query(
                    collection,
                    arrayOf(MediaStore.Audio.Media._ID, MediaStore.Audio.Media.DATA),
                    "${MediaStore.Audio.Media._ID} IN (${page.joinToString(",") { "?" }})",
                    page.map { it.toString() }.toTypedArray(),
                    null,
                )?.use { cursor ->
                    while (cursor.moveToNext()) {
                        paths[cursor.getLong(0)] = cursor.getString(1)
                    }
                } ?: return null
            }
            paths
        } catch (e: Exception) {
            null
        }

    /**
     * Whether [value] can be opened for reading now: a `content:` URI through
     * the content resolver (a deleted track or a file gone from its row
     * fails), a `file:` URI as a readable file. Anything else: false.
     */
    private fun canOpen(context: Context, value: String): Boolean =
        try {
            val uri = Uri.parse(value)
            when (uri.scheme) {
                "content" ->
                    context.contentResolver.openFileDescriptor(uri, "r")?.use { true } ?: false
                "file" -> uri.path?.let { File(it).canRead() } ?: false
                else -> false
            }
        } catch (e: Exception) {
            // FileNotFoundException, SecurityException, IllegalArgumentException, …
            false
        }

    companion object {
        const val CHANNEL = "offbeat/player_sources"

        // Ids per MediaStore query (SQLite allows 999 bound arguments).
        const val PAGE = 500
    }
}
