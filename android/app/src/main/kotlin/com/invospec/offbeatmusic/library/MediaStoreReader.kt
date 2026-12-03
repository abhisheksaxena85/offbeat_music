package com.invospec.offbeatmusic.library

// WI-022: the MediaStore.Audio queries behind `listItems` and `readItems`,
// the per-file pass behind `readFiles` (MediaMetadataRetriever: genre and
// embedded picture; WI-042: ReplayGain tags read from the file's bytes,
// [ReplayGainTags]) and the sidecar lyrics behind `readLyrics`. Runs on the
// plugin's worker thread; `readFiles` hands its files to a pool of four
// threads (WI-052). Columns a platform level does not have are left
// out of the projection and of the answer.
//
// `maxSdk` (device harness only) reads as on that lower level, so the
// Android 10-and-older path can be run on a newer emulator.

import android.content.ContentUris
import android.content.Context
import android.database.Cursor
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.media.MediaMetadataRetriever
import android.net.Uri
import android.os.Build
import android.os.ParcelFileDescriptor
import android.provider.MediaStore
import androidx.annotation.ChecksSdkIntAtLeast
import androidx.annotation.RequiresApi
import java.io.ByteArrayOutputStream
import java.io.File
import java.io.FileInputStream
import java.io.IOException
import java.io.InputStream
import java.nio.ByteBuffer
import java.nio.channels.FileChannel
import java.nio.charset.CharacterCodingException
import java.nio.charset.CodingErrorAction
import java.util.Locale
import java.util.concurrent.ExecutionException
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors

internal class MediaStoreReader(private val context: Context) {

    private val collection = MediaStore.Audio.Media.EXTERNAL_CONTENT_URI

    /** The level to read as: the device's, or [maxSdk] when lower. */
    private class Level(maxSdk: Int?) {
        val sdk = minOf(Build.VERSION.SDK_INT, maxSdk ?: Int.MAX_VALUE)

        @ChecksSdkIntAtLeast(parameter = 0)
        fun atLeast(level: Int): Boolean =
            sdk >= level && Build.VERSION.SDK_INT >= level
    }

    /**
     * Every music item with the cheap columns only, as parallel arrays (see
     * `MediaStoreMusicSource`). On API 30+ the volume marks are read first,
     * so a change made while listing is also seen by the next scan.
     */
    fun listItems(maxSdk: Int? = null): Map<String, Any?> {
        val level = Level(maxSdk)
        val marks = if (level.atLeast(Build.VERSION_CODES.R)) volumeMarks() else emptyMap()
        val projection = buildList {
            add(MediaStore.Audio.Media._ID)
            add(MediaStore.Audio.Media.DATE_MODIFIED)
            if (level.atLeast(Build.VERSION_CODES.Q)) add(MediaStore.Audio.Media.VOLUME_NAME)
            if (level.atLeast(Build.VERSION_CODES.R)) {
                add(MediaStore.Audio.Media.GENERATION_MODIFIED)
            }
        }.toTypedArray()

        val cursor = context.contentResolver.query(
            collection,
            projection,
            MUSIC,
            null,
            "${MediaStore.Audio.Media._ID} ASC",
        ) ?: throw IllegalStateException("MediaStore gave no cursor")

        return cursor.use { c ->
            val count = c.count
            val ids = LongArray(count)
            val dates = LongArray(count)
            val generations = LongArray(count)
            val volumeIndex = IntArray(count)
            val volumes = mutableListOf<String>()
            val indexOfVolume = HashMap<String, Int>()

            val idCol = c.getColumnIndexOrThrow(MediaStore.Audio.Media._ID)
            val dateCol = c.getColumnIndexOrThrow(MediaStore.Audio.Media.DATE_MODIFIED)
            val volumeCol = c.getColumnIndex(MediaStore.Audio.Media.VOLUME_NAME)
            val generationCol = c.getColumnIndex(MediaStore.Audio.Media.GENERATION_MODIFIED)
            var row = 0
            while (row < count && c.moveToNext()) {
                ids[row] = c.getLong(idCol)
                // Null dates are 0 here and in readItems, so they still match.
                dates[row] = if (c.isNull(dateCol)) 0L else c.getLong(dateCol)
                if (volumeCol >= 0) {
                    val name = c.getString(volumeCol) ?: MediaStore.VOLUME_EXTERNAL
                    volumeIndex[row] = indexOfVolume.getOrPut(name) {
                        volumes.add(name)
                        volumes.size - 1
                    }
                }
                if (generationCol >= 0) generations[row] = c.getLong(generationCol)
                row++
            }

            buildMap {
                put("ids", ids.copyOf(row))
                put("dateModified", dates.copyOf(row))
                if (volumeCol >= 0) {
                    put("volumes", volumes)
                    put("volumeIndex", volumeIndex.copyOf(row))
                }
                if (generationCol >= 0) {
                    put("generations", generations.copyOf(row))
                    put("marks", marks)
                }
            }
        }
    }

    /** One map per id that is still a music item, in `_ID` order. */
    fun readItems(ids: LongArray, maxSdk: Int? = null): List<Map<String, Any?>> {
        val columns = readColumns(Level(maxSdk))
        val projection = columns.map { it.column }.toTypedArray()
        val rows = ArrayList<Map<String, Any?>>(ids.size)
        for (start in ids.indices step CHUNK) {
            val chunk = ids.copyOfRange(start, minOf(start + CHUNK, ids.size))
            val placeholders = chunk.joinToString(",") { "?" }
            val cursor = context.contentResolver.query(
                collection,
                projection,
                "$MUSIC AND ${MediaStore.Audio.Media._ID} IN ($placeholders)",
                chunk.map { it.toString() }.toTypedArray(),
                "${MediaStore.Audio.Media._ID} ASC",
            ) ?: throw IllegalStateException("MediaStore gave no cursor")
            cursor.use { c ->
                val indices = columns.map { c.getColumnIndexOrThrow(it.column) }
                while (c.moveToNext()) {
                    val row = HashMap<String, Any?>(columns.size + 1)
                    columns.forEachIndexed { i, column ->
                        row[column.key] = column.read(c, indices[i])
                    }
                    val id = row["id"] as Long
                    row["uri"] = ContentUris.withAppendedId(collection, id).toString()
                    rows.add(row)
                }
            }
        }
        return rows
    }

    /**
     * The per-file pass: opens each file in [ids] once with
     * MediaMetadataRetriever when something is wanted from it: the genre tag
     * for ids in [genreIds], the year tag (else the date tag) for ids in
     * [yearIds], the embedded picture while its group in
     * [artworkGroups] (parallel to [ids]; -1 for none) has none yet, the
     * ReplayGain tags for ids in [gainIds] (WI-042, [ReplayGainTags]: the
     * retriever does not expose them). The picture comes scaled to each of
     * [sizes] (longest edge). A file that cannot be opened gives nothing.
     * One map per id that gave something.
     */
    fun readFiles(
        ids: LongArray,
        genreIds: Set<Long>,
        yearIds: Set<Long>,
        gainIds: Set<Long>,
        artworkGroups: LongArray,
        sizes: IntArray,
    ): List<Map<String, Any?>> {
        // WI-052: the files are read on [FILE_THREADS] threads (one open
        // cost 17-54 ms; a first scan of 10 000 files took minutes). The
        // files of one artwork group stay together, in order, on one
        // thread, so a group still gets at most one picture: the first of
        // its files that has one. Answers keep the order of [ids].
        val tasks = LinkedHashMap<Long, MutableList<Int>>()
        val singles = ArrayList<List<Int>>()
        ids.indices.forEach { i ->
            val group = artworkGroups.getOrElse(i) { -1L }
            if (group >= 0) tasks.getOrPut(group) { ArrayList() }.add(i) else singles.add(listOf(i))
        }
        val answers = arrayOfNulls<Map<String, Any?>>(ids.size)
        val futures = (tasks.values + singles).map { indices ->
            filePool.submit {
                var pictureFound = false
                for (i in indices) {
                    val answer = readFile(
                        ids[i],
                        wantGenre = ids[i] in genreIds,
                        wantYear = ids[i] in yearIds,
                        wantGain = ids[i] in gainIds,
                        wantPicture = artworkGroups.getOrElse(i) { -1L } >= 0 && !pictureFound,
                        sizes = sizes,
                    )
                    if (answer?.containsKey("artwork") == true) pictureFound = true
                    answers[i] = answer
                }
            }
        }
        for (future in futures) {
            try {
                future.get()
            } catch (e: ExecutionException) {
                throw e.cause ?: e
            }
        }
        return answers.filterNotNull()
    }

    /** What [readFiles] wants from one file, or null when nothing. */
    private fun readFile(
        id: Long,
        wantGenre: Boolean,
        wantYear: Boolean,
        wantGain: Boolean,
        wantPicture: Boolean,
        sizes: IntArray,
    ): Map<String, Any?>? {
        if (!wantGenre && !wantYear && !wantPicture && !wantGain) return null
        val answer = HashMap<String, Any?>()
        val uri = ContentUris.withAppendedId(collection, id)
        if (wantGenre || wantYear || wantPicture) {
            readWithRetriever(uri, wantGenre, wantYear, wantPicture, sizes, answer)
        }
        if (wantGain) {
            readGain(uri)?.let { answer["gain"] = it }
        }
        if (answer.isEmpty()) return null
        answer["id"] = id
        return answer
    }

    /** The ReplayGain tag texts of the file at [uri], or null for none. */
    private fun readGain(uri: Uri): Map<String, String>? {
        try {
            val descriptor: ParcelFileDescriptor =
                context.contentResolver.openFileDescriptor(uri, "r") ?: return null
            descriptor.use { pfd ->
                FileInputStream(pfd.fileDescriptor).use { input ->
                    return ReplayGainTags.read(input.channel).ifEmpty { null }
                }
            }
        } catch (e: SecurityException) {
            throw e
        } catch (e: IOException) {
            // Unreadable file: no gain from it.
        } catch (e: RuntimeException) {
            // Malformed file: no gain from it.
        }
        return null
    }

    private fun readWithRetriever(
        uri: Uri,
        wantGenre: Boolean,
        wantYear: Boolean,
        wantPicture: Boolean,
        sizes: IntArray,
        answer: MutableMap<String, Any?>,
    ) {
        val retriever = MediaMetadataRetriever()
        try {
            retriever.setDataSource(context, uri)
            if (wantGenre) {
                retriever.extractMetadata(MediaMetadataRetriever.METADATA_KEY_GENRE)
                    ?.let { answer["genre"] = it }
            }
            if (wantYear) {
                (retriever.extractMetadata(MediaMetadataRetriever.METADATA_KEY_YEAR)
                    ?: retriever.extractMetadata(MediaMetadataRetriever.METADATA_KEY_DATE))
                    ?.let { answer["year"] = it }
            }
            if (wantPicture) {
                retriever.embeddedPicture?.let { scaledPictures(it, sizes) }?.let {
                    answer["artwork"] = it
                }
            }
        } catch (e: SecurityException) {
            throw e
        } catch (e: RuntimeException) {
            // Unreadable or malformed file: nothing from it.
        } finally {
            try {
                retriever.release()
            } catch (e: Exception) {
                // Nothing left to free.
            }
        }
    }

    /**
     * The text of the `.lrc` file with the item's file name next to it
     * (`t01.flac` → `t01.lrc` or `t01.LRC`), or null. Read by file path from
     * `DATA`: Android 9 and older with READ_EXTERNAL_STORAGE, Android 10
     * through `requestLegacyExternalStorage`, Android 11+ through the
     * media permission (checked on API 30 and 37 emulators).
     */
    fun readLyrics(id: Long): String? {
        @Suppress("DEPRECATION")
        val data = MediaStore.Audio.Media.DATA
        val cursor = context.contentResolver.query(
            ContentUris.withAppendedId(collection, id), arrayOf(data), null, null, null,
        ) ?: return null
        val path = cursor.use { c ->
            if (c.moveToFirst() && !c.isNull(0)) c.getString(0) else null
        } ?: return null
        val base = withoutExtension(path)
        for (candidate in listOf("$base.lrc", "$base.LRC")) {
            val file = File(candidate)
            try {
                if (file.isFile && file.canRead()) {
                    return file.inputStream().use { decodeText(it) }
                }
            } catch (e: SecurityException) {
                throw e
            } catch (e: Exception) {
                // Not readable: no lyrics from this file.
            }
        }
        return null
    }

    @RequiresApi(Build.VERSION_CODES.R)
    private fun volumeMarks(): Map<String, Map<String, Any>> =
        MediaStore.getExternalVolumeNames(context).associateWith { volume ->
            mapOf(
                "version" to MediaStore.getVersion(context, volume),
                "generation" to MediaStore.getGeneration(context, volume),
            )
        }

    private class Column(val column: String, val key: String, val number: Boolean) {
        fun read(cursor: Cursor, index: Int): Any? = when {
            cursor.isNull(index) -> null
            number -> cursor.getLong(index)
            else -> cursor.getString(index)
        }
    }

    private fun readColumns(level: Level): List<Column> {
        fun number(column: String, key: String) = Column(column, key, true)
        fun text(column: String, key: String) = Column(column, key, false)
        return buildList {
            add(number(MediaStore.Audio.Media._ID, "id"))
            add(text(MediaStore.Audio.Media.TITLE, "title"))
            add(text(MediaStore.Audio.Media.DISPLAY_NAME, "displayName"))
            add(text(MediaStore.Audio.Media.ARTIST, "artist"))
            add(number(MediaStore.Audio.Media.ARTIST_ID, "artistId"))
            add(text(MediaStore.Audio.Media.ALBUM, "album"))
            add(number(MediaStore.Audio.Media.ALBUM_ID, "albumId"))
            add(number(MediaStore.Audio.Media.TRACK, "track"))
            add(number(MediaStore.Audio.Media.YEAR, "year"))
            add(number(MediaStore.Audio.Media.DURATION, "duration"))
            add(text(MediaStore.Audio.Media.MIME_TYPE, "mimeType"))
            add(number(MediaStore.Audio.Media.SIZE, "size"))
            add(number(MediaStore.Audio.Media.DATE_ADDED, "dateAdded"))
            add(number(MediaStore.Audio.Media.DATE_MODIFIED, "dateModified"))
            if (level.atLeast(Build.VERSION_CODES.Q)) {
                add(text(MediaStore.Audio.Media.VOLUME_NAME, "volume"))
                add(text(MediaStore.Audio.Media.RELATIVE_PATH, "relativePath"))
            } else {
                @Suppress("DEPRECATION")
                add(text(MediaStore.Audio.Media.DATA, "data"))
            }
            if (level.atLeast(Build.VERSION_CODES.R)) {
                add(text(MediaStore.Audio.Media.ALBUM_ARTIST, "albumArtist"))
                add(text(MediaStore.Audio.Media.GENRE, "genre"))
                add(text(MediaStore.Audio.Media.DISC_NUMBER, "discNumber"))
                add(number(MediaStore.Audio.Media.BITRATE, "bitrate"))
            }
            if (level.atLeast(Build.VERSION_CODES.BAKLAVA)) {
                add(number(MediaStore.Audio.Media.SAMPLERATE, "sampleRate"))
                add(number(MediaStore.Audio.Media.BITS_PER_SAMPLE, "bitsPerSample"))
            }
        }
    }

    private companion object {
        /** Threads of the per-file pass (WI-052). */
        const val FILE_THREADS = 4

        /** Shared by every reader; daemon threads, so they never keep the process alive. */
        val filePool: ExecutorService by lazy {
            Executors.newFixedThreadPool(FILE_THREADS) { runnable ->
                Thread(runnable, "OffbeatFiles").apply { isDaemon = true }
            }
        }

        /** Sidecar files larger than this are not lyrics. */
        const val MAX_LYRICS_BYTES = 512 * 1024

        /** JPEG quality of scaled pictures. */
        const val JPEG_QUALITY = 90

        fun withoutExtension(name: String): String {
            val slash = name.lastIndexOf('/')
            val dot = name.lastIndexOf('.')
            return if (dot > slash + 1) name.substring(0, dot) else name
        }

        /** UTF-8 (BOM dropped), else ISO-8859-1; null when too large. */
        fun decodeText(input: InputStream): String? {
            val bytes = input.readBytes()
            if (bytes.size > MAX_LYRICS_BYTES) return null
            val start = if (bytes.size >= 3 &&
                bytes[0] == 0xEF.toByte() && bytes[1] == 0xBB.toByte() && bytes[2] == 0xBF.toByte()
            ) 3 else 0
            val buffer = ByteBuffer.wrap(bytes, start, bytes.size - start)
            return try {
                Charsets.UTF_8.newDecoder()
                    .onMalformedInput(CodingErrorAction.REPORT)
                    .onUnmappableCharacter(CodingErrorAction.REPORT)
                    .decode(buffer)
                    .toString()
            } catch (e: CharacterCodingException) {
                String(bytes, start, bytes.size - start, Charsets.ISO_8859_1)
            }
        }

        fun isJpegOrPng(bytes: ByteArray): Boolean =
            (bytes.size > 3 && bytes[0] == 0xFF.toByte() && bytes[1] == 0xD8.toByte()) ||
                (bytes.size > 8 && bytes[0] == 0x89.toByte() && bytes[1] == 'P'.code.toByte() &&
                    bytes[2] == 'N'.code.toByte() && bytes[3] == 'G'.code.toByte())

        /**
         * [picture] at each of [sizes] (longest edge): the bytes as they are
         * when the picture is a JPEG or PNG no larger than the size, else
         * decoded once (subsampled close to the largest size needed), scaled
         * and encoded as JPEG. Null when it cannot be decoded.
         */
        fun scaledPictures(picture: ByteArray, sizes: IntArray): List<ByteArray>? {
            val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
            BitmapFactory.decodeByteArray(picture, 0, picture.size, bounds)
            val width = bounds.outWidth
            val height = bounds.outHeight
            if (width <= 0 || height <= 0) return null
            val longest = maxOf(width, height)
            val keepAsIs = isJpegOrPng(picture)
            val largestScaled = sizes.filter { !keepAsIs || it < longest }.maxOrNull()

            var decoded: Bitmap? = null
            if (largestScaled != null) {
                var sample = 1
                while (longest / (sample * 2) >= minOf(largestScaled, longest)) sample *= 2
                decoded = BitmapFactory.decodeByteArray(
                    picture, 0, picture.size,
                    BitmapFactory.Options().apply { inSampleSize = sample },
                ) ?: return null
            }
            try {
                return sizes.map { edge ->
                    val source = decoded
                    if (source == null || (keepAsIs && edge >= longest)) {
                        picture
                    } else {
                        val scale = minOf(1.0, edge.toDouble() / maxOf(source.width, source.height))
                        val w = maxOf(1, Math.round(source.width * scale).toInt())
                        val h = maxOf(1, Math.round(source.height * scale).toInt())
                        val scaled = if (w == source.width && h == source.height) {
                            source
                        } else {
                            Bitmap.createScaledBitmap(source, w, h, true)
                        }
                        try {
                            ByteArrayOutputStream().use { out ->
                                scaled.compress(Bitmap.CompressFormat.JPEG, JPEG_QUALITY, out)
                                out.toByteArray()
                            }
                        } finally {
                            if (scaled !== source) scaled.recycle()
                        }
                    }
                }
            } finally {
                decoded?.recycle()
            }
        }

        /** Music only: no ringtones, notifications, alarms or recordings. */
        const val MUSIC = "${MediaStore.Audio.Media.IS_MUSIC} != 0"

        /** Ids per `IN (...)` list, well under SQLite's 999 arguments. */
        const val CHUNK = 500
    }
}

/**
 * WI-042: the ReplayGain tags of one file, read from its bytes
 * (MediaMetadataRetriever does not expose them): ID3v2.2–2.4 `TXXX` frames
 * (MP3), FLAC's Vorbis comment block, the comment header of Ogg Vorbis and
 * Opus files, and MP4 freeform atoms (`----:com.apple.iTunes:replaygain_*`).
 * Big parts (pictures, audio) are skipped by seeking, never read.
 *
 * Answers the raw tag texts, keyed `trackGain`, `trackPeak`, `albumGain`,
 * `albumPeak` (ReplayGain) and `r128TrackGain`, `r128AlbumGain` (Opus);
 * Dart reads the numbers (`ReplayGain.fromTags`). The first value of a key
 * wins. A malformed file gives what was read before the fault.
 */
internal object ReplayGainTags {

    fun read(channel: FileChannel): Map<String, String> {
        val found = HashMap<String, String>()
        val file = Source { pos, n -> readAt(channel, pos, n) }
        val size = channel.size()
        var start = 0L
        var head = file.read(0, 12) ?: return found
        if (ascii(head, 0, 3) == "ID3") {
            start = readId3(file, 0, found)
            // A FLAC file may carry an ID3 tag in front of its own header.
            head = file.read(start, 12) ?: return found
        }
        when {
            ascii(head, 0, 4) == "fLaC" -> readFlac(file, start + 4, found)
            ascii(head, 0, 4) == "OggS" -> readOgg(channel, start, found)
            ascii(head, 4, 4) == "ftyp" -> readMp4(file, start, size, found, 0)
        }
        return found
    }

    /** Reads [n] bytes at [pos]; null when the source ends before. */
    private fun interface Source {
        fun read(pos: Long, n: Int): ByteArray?
    }

    private fun arraySource(bytes: ByteArray) = Source { pos, n ->
        if (pos < 0 || n < 0 || pos + n > bytes.size) {
            null
        } else {
            bytes.copyOfRange(pos.toInt(), pos.toInt() + n)
        }
    }

    private fun readAt(channel: FileChannel, pos: Long, n: Int): ByteArray? {
        if (pos < 0 || n < 0) return null
        val buffer = ByteBuffer.allocate(n)
        var at = pos
        while (buffer.hasRemaining()) {
            val read = channel.read(buffer, at)
            if (read <= 0) return null
            at += read
        }
        return buffer.array()
    }

    private fun keyOf(name: String): String? = when (name.trim().uppercase(Locale.ROOT)) {
        "REPLAYGAIN_TRACK_GAIN" -> "trackGain"
        "REPLAYGAIN_TRACK_PEAK" -> "trackPeak"
        "REPLAYGAIN_ALBUM_GAIN" -> "albumGain"
        "REPLAYGAIN_ALBUM_PEAK" -> "albumPeak"
        "R128_TRACK_GAIN" -> "r128TrackGain"
        "R128_ALBUM_GAIN" -> "r128AlbumGain"
        else -> null
    }

    private fun put(found: MutableMap<String, String>, name: String, value: String) {
        val key = keyOf(name) ?: return
        val text = value.trim().trimEnd('\u0000')
        if (text.isNotEmpty() && key !in found) found[key] = text
    }

    // ID3v2 -------------------------------------------------------------------

    /** Reads the ID3v2 tag at [offset]; returns the offset after it. */
    private fun readId3(src: Source, offset: Long, found: MutableMap<String, String>): Long {
        val header = src.read(offset, 10) ?: return offset
        val major = header[3].toInt() and 0xFF
        val flags = header[5].toInt() and 0xFF
        val size = syncsafe(header, 6)
        val footer = if (major == 4 && flags and 0x10 != 0) 10 else 0
        val end = offset + 10 + size + footer
        if (major !in 2..4 || size <= 0) return end
        if (flags and 0x80 != 0 && major < 4) {
            // The whole tag is unsynchronised (v2.2 / v2.3): undone in memory.
            if (size > MAX_UNSYNCHRONISED_TAG) return end
            val bytes = src.read(offset + 10, size) ?: return end
            val plain = resynchronised(bytes)
            readId3Frames(arraySource(plain), 0, plain.size.toLong(), major, flags, found)
        } else {
            readId3Frames(src, offset + 10, offset + 10 + size, major, flags, found)
        }
        return end
    }

    private fun readId3Frames(
        src: Source,
        start: Long,
        end: Long,
        major: Int,
        tagFlags: Int,
        found: MutableMap<String, String>,
    ) {
        var pos = start
        if (tagFlags and 0x40 != 0 && major >= 3) {
            // Extended header: v2.4 counts itself (syncsafe), v2.3 does not.
            val ext = src.read(pos, 4) ?: return
            pos += if (major == 4) syncsafe(ext, 0).toLong() else int32(ext, 0) + 4L
        }
        val headerSize = if (major == 2) 6 else 10
        while (pos + headerSize <= end) {
            val h = src.read(pos, headerSize) ?: return
            if (h[0].toInt() == 0) return // Padding.
            val id: String
            val size: Long
            var frameFlags = 0
            if (major == 2) {
                id = ascii(h, 0, 3)
                size = int24(h, 3).toLong()
            } else {
                id = ascii(h, 0, 4)
                size = if (major == 4) syncsafe(h, 4).toLong() else int32(h, 4)
                frameFlags = h[9].toInt() and 0xFF
            }
            if (size < 0 || pos + headerSize + size > end) return
            if ((id == "TXXX" || id == "TXX") && size in 1..MAX_TEXT) {
                src.read(pos + headerSize, size.toInt())
                    ?.let { frameData(it, major, frameFlags) }
                    ?.let { readTxxx(it, found) }
            }
            pos += headerSize + size
        }
    }

    /** The frame's text bytes, or null when compressed or encrypted. */
    private fun frameData(data: ByteArray, major: Int, flags: Int): ByteArray? {
        var skip = 0
        var unsynchronised = false
        when (major) {
            3 -> {
                if (flags and 0xC0 != 0) return null // Compressed / encrypted.
                if (flags and 0x20 != 0) skip += 1 // Group id.
            }
            4 -> {
                if (flags and 0x0C != 0) return null // Compressed / encrypted.
                if (flags and 0x40 != 0) skip += 1 // Group id.
                if (flags and 0x01 != 0) skip += 4 // Data length indicator.
                unsynchronised = flags and 0x02 != 0
            }
        }
        if (skip >= data.size) return null
        val bytes = data.copyOfRange(skip, data.size)
        return if (unsynchronised) resynchronised(bytes) else bytes
    }

    /** `TXXX`: encoding, description, value. */
    private fun readTxxx(data: ByteArray, found: MutableMap<String, String>) {
        if (data.isEmpty()) return
        val encoding = data[0].toInt()
        val charset = when (encoding) {
            0 -> Charsets.ISO_8859_1
            1 -> Charsets.UTF_16
            2 -> Charsets.UTF_16BE
            3 -> Charsets.UTF_8
            else -> return
        }
        val wide = encoding == 1 || encoding == 2
        val descEnd = terminator(data, 1, wide)
        if (descEnd < 0) return
        val description = String(data, 1, descEnd - 1, charset)
        val valueStart = descEnd + if (wide) 2 else 1
        if (valueStart > data.size) return
        val valueEnd = terminator(data, valueStart, wide).let { if (it < 0) data.size else it }
        put(found, description, String(data, valueStart, valueEnd - valueStart, charset))
    }

    /** Index of the string end (0, or 00 00 aligned when [wide]); -1 when none. */
    private fun terminator(data: ByteArray, from: Int, wide: Boolean): Int {
        if (!wide) {
            for (i in from until data.size) if (data[i].toInt() == 0) return i
            return -1
        }
        var i = from
        while (i + 1 < data.size) {
            if (data[i].toInt() == 0 && data[i + 1].toInt() == 0) return i
            i += 2
        }
        return -1
    }

    /** Undoes ID3 unsynchronisation: `FF 00` → `FF`. */
    private fun resynchronised(bytes: ByteArray): ByteArray {
        val out = ByteArrayOutputStream(bytes.size)
        var i = 0
        while (i < bytes.size) {
            val b = bytes[i]
            out.write(b.toInt())
            i += if (b == 0xFF.toByte() && i + 1 < bytes.size && bytes[i + 1].toInt() == 0) 2 else 1
        }
        return out.toByteArray()
    }

    // FLAC and Vorbis comments -------------------------------------------------

    private fun readFlac(src: Source, start: Long, found: MutableMap<String, String>) {
        var pos = start
        repeat(MAX_FLAC_BLOCKS) {
            val h = src.read(pos, 4) ?: return
            val last = h[0].toInt() and 0x80 != 0
            val type = h[0].toInt() and 0x7F
            val length = int24(h, 1).toLong()
            if (type == 4) {
                readVorbisComments(src, pos + 4, found)
                return
            }
            if (last || type == 127) return
            pos += 4 + length
        }
    }

    /** A Vorbis comment structure (little-endian lengths) at [start]. */
    private fun readVorbisComments(src: Source, start: Long, found: MutableMap<String, String>) {
        var pos = start
        val vendor = uint32le(src.read(pos, 4) ?: return)
        pos += 4 + vendor
        val count = uint32le(src.read(pos, 4) ?: return)
        pos += 4
        var i = 0L
        while (i < minOf(count, MAX_COMMENTS)) {
            val length = uint32le(src.read(pos, 4) ?: return)
            pos += 4
            if (length in 1..MAX_TEXT) {
                val text = String(src.read(pos, length.toInt()) ?: return, Charsets.UTF_8)
                val eq = text.indexOf('=')
                if (eq > 0) put(found, text.substring(0, eq), text.substring(eq + 1))
            }
            pos += length
            i++
        }
    }

    // Ogg (Vorbis, Opus) -------------------------------------------------------

    /**
     * The comment header is the second packet of the first logical stream
     * and starts on its second page (Vorbis I §4.2, RFC 7845 §3). It is read
     * through [OggPayload], the stream's page payloads joined up.
     */
    private fun readOgg(channel: FileChannel, start: Long, found: MutableMap<String, String>) {
        val payload = OggPayload(channel, start)
        val magic = payload.read(0, 8) ?: return
        when {
            magic[0].toInt() == 3 && ascii(magic, 1, 6) == "vorbis" ->
                readVorbisComments(payload, 7, found)
            ascii(magic, 0, 8) == "OpusTags" -> readVorbisComments(payload, 8, found)
        }
    }

    /**
     * The payloads of the pages after the first one of the stream that
     * starts at [start], as one run of bytes; pages are mapped as reads
     * reach them, reading only their headers.
     */
    private class OggPayload(private val channel: FileChannel, start: Long) : Source {
        /** Mapped payload pieces: logical start, file position, length. */
        private val pieces = ArrayList<LongArray>()
        private var mapped = 0L
        private var nextPage: Long = -1
        private var serial = -1L
        private var pages = 0

        init {
            readAt(channel, start, 27)?.let { first ->
                if (ascii(first, 0, 4) == "OggS") {
                    serial = uint32le(first.copyOfRange(14, 18))
                    nextPage = pageEnd(start, first)
                }
            }
        }

        /** The position after the page at [pos] with [header] (27 bytes). */
        private fun pageEnd(pos: Long, header: ByteArray): Long {
            val segments = header[26].toInt() and 0xFF
            val table = readAt(channel, pos + 27, segments) ?: return -1
            val payload = table.sumOf { it.toInt() and 0xFF }
            return pos + 27 + segments + payload
        }

        private fun mapUpTo(end: Long): Boolean {
            while (mapped < end) {
                if (nextPage < 0 || pages >= MAX_OGG_PAGES) return false
                val pos = nextPage
                val header = readAt(channel, pos, 27) ?: return false
                if (ascii(header, 0, 4) != "OggS") return false
                val segments = header[26].toInt() and 0xFF
                val table = readAt(channel, pos + 27, segments) ?: return false
                val length = table.sumOf { it.toInt() and 0xFF }.toLong()
                nextPage = pos + 27 + segments + length
                pages++
                if (uint32le(header.copyOfRange(14, 18)) != serial) continue
                pieces.add(longArrayOf(mapped, pos + 27 + segments, length))
                mapped += length
            }
            return true
        }

        override fun read(pos: Long, n: Int): ByteArray? {
            if (pos < 0 || n < 0 || !mapUpTo(pos + n)) return null
            val out = ByteArray(n)
            var done = 0
            for (piece in pieces) {
                if (done == n) break
                val (logical, file, length) = Triple(piece[0], piece[1], piece[2])
                val want = pos + done
                if (want >= logical + length || want < logical) continue
                val take = minOf((logical + length - want).toInt(), n - done)
                val bytes = readAt(channel, file + (want - logical), take) ?: return null
                bytes.copyInto(out, done)
                done += take
            }
            return if (done == n) out else null
        }
    }

    // MP4 ----------------------------------------------------------------------

    /** Walks the atoms in [start, end); the path to the tags is moov/udta/meta/ilst. */
    private fun readMp4(
        src: Source,
        start: Long,
        end: Long,
        found: MutableMap<String, String>,
        depth: Int,
    ) {
        if (depth > MAX_MP4_DEPTH) return
        var pos = start
        while (pos + 8 <= end) {
            val h = src.read(pos, 8) ?: return
            var size = int32(h, 0)
            val type = ascii(h, 4, 4)
            var header = 8L
            if (size == 1L) {
                size = int64(src.read(pos + 8, 8) ?: return)
                header = 16
            } else if (size == 0L) {
                size = end - pos
            }
            if (size < header || pos + size > end) return
            val body = pos + header
            val bodyEnd = pos + size
            when (type) {
                "moov", "udta", "ilst" -> readMp4(src, body, bodyEnd, found, depth + 1)
                "meta" -> {
                    // iTunes: a full box (4 bytes version and flags) before
                    // the children; QuickTime: `hdlr` straight away.
                    val next = src.read(body, 8) ?: return
                    val children = if (ascii(next, 4, 4) == "hdlr") body else body + 4
                    readMp4(src, children, bodyEnd, found, depth + 1)
                }
                "----" -> readFreeform(src, body, bodyEnd, found)
            }
            pos += size
        }
    }

    /** A freeform item: `mean`, `name` and `data` children. */
    private fun readFreeform(src: Source, start: Long, end: Long, found: MutableMap<String, String>) {
        var name: String? = null
        var value: String? = null
        var pos = start
        while (pos + 8 <= end) {
            val h = src.read(pos, 8) ?: return
            val size = int32(h, 0)
            if (size < 8 || pos + size > end) return
            when (ascii(h, 4, 4)) {
                // Both after 4 bytes of version and flags; `data` then has
                // 4 bytes of locale before the text.
                "name" -> if (size - 12 in 1..MAX_TEXT) {
                    name = src.read(pos + 12, (size - 12).toInt())?.let { String(it, Charsets.UTF_8) }
                }
                "data" -> if (size - 16 in 1..MAX_TEXT) {
                    value = src.read(pos + 16, (size - 16).toInt())?.let { String(it, Charsets.UTF_8) }
                }
            }
            pos += size
        }
        val itemName = name
        val itemValue = value
        if (itemName != null && itemValue != null) put(found, itemName, itemValue)
    }

    // Numbers ------------------------------------------------------------------

    private fun ascii(b: ByteArray, from: Int, n: Int): String =
        if (from + n > b.size) "" else String(b, from, n, Charsets.ISO_8859_1)

    private fun u(b: ByteArray, i: Int) = b[i].toInt() and 0xFF

    private fun syncsafe(b: ByteArray, i: Int): Int =
        (u(b, i) and 0x7F shl 21) or (u(b, i + 1) and 0x7F shl 14) or
            (u(b, i + 2) and 0x7F shl 7) or (u(b, i + 3) and 0x7F)

    private fun int24(b: ByteArray, i: Int): Int =
        (u(b, i) shl 16) or (u(b, i + 1) shl 8) or u(b, i + 2)

    /** Unsigned 32-bit big-endian. */
    private fun int32(b: ByteArray, i: Int): Long =
        ((u(b, i).toLong() shl 24) or (u(b, i + 1).toLong() shl 16) or
            (u(b, i + 2).toLong() shl 8) or u(b, i + 3).toLong())

    private fun int64(b: ByteArray): Long = (int32(b, 0) shl 32) or int32(b, 4)

    /** Unsigned 32-bit little-endian. */
    private fun uint32le(b: ByteArray): Long =
        (u(b, 0).toLong() or (u(b, 1).toLong() shl 8) or
            (u(b, 2).toLong() shl 16) or (u(b, 3).toLong() shl 24))

    /** A text frame or comment longer than this is not a gain tag. */
    private const val MAX_TEXT = 4096L

    /** Unsynchronised v2.2 / v2.3 tags read into memory up to this size. */
    private const val MAX_UNSYNCHRONISED_TAG = 4 * 1024 * 1024

    private const val MAX_FLAC_BLOCKS = 64
    private const val MAX_COMMENTS = 1024L
    private const val MAX_OGG_PAGES = 2048
    private const val MAX_MP4_DEPTH = 6
}
