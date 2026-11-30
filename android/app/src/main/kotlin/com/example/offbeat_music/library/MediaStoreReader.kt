package com.example.offbeat_music.library

// WI-022: the MediaStore.Audio queries behind `listItems` and `readItems`,
// the per-file pass behind `readFiles` (MediaMetadataRetriever: genre and
// embedded picture) and the sidecar lyrics behind `readLyrics`. Runs on the
// plugin's worker thread. Columns a platform level does not have are left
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
import android.os.Build
import android.provider.MediaStore
import androidx.annotation.ChecksSdkIntAtLeast
import androidx.annotation.RequiresApi
import java.io.ByteArrayOutputStream
import java.io.File
import java.io.InputStream
import java.nio.ByteBuffer
import java.nio.charset.CharacterCodingException
import java.nio.charset.CodingErrorAction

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
     * [artworkGroups] (parallel to [ids]; -1 for none) has none yet. The
     * picture comes scaled to each of [sizes] (longest edge). A file that
     * cannot be opened gives nothing. One map per id that gave something.
     */
    fun readFiles(
        ids: LongArray,
        genreIds: Set<Long>,
        yearIds: Set<Long>,
        artworkGroups: LongArray,
        sizes: IntArray,
    ): List<Map<String, Any?>> {
        val groupsDone = HashSet<Long>()
        val answers = ArrayList<Map<String, Any?>>()
        ids.forEachIndexed { i, id ->
            val wantGenre = id in genreIds
            val wantYear = id in yearIds
            val group = artworkGroups.getOrElse(i) { -1L }
            val wantPicture = group >= 0 && group !in groupsDone
            if (!wantGenre && !wantYear && !wantPicture) return@forEachIndexed
            val answer = HashMap<String, Any?>()
            val retriever = MediaMetadataRetriever()
            try {
                retriever.setDataSource(context, ContentUris.withAppendedId(collection, id))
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
                        groupsDone.add(group)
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
            if (answer.isNotEmpty()) {
                answer["id"] = id
                answers.add(answer)
            }
        }
        return answers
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
