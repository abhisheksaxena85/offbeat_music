package com.invospec.offbeatmusic.library

// WI-057: the tags of a WAV file, read from its bytes (Android's WAV
// extractor reads none, so MediaStore and MediaMetadataRetriever show the
// file name and folder instead).

import java.nio.ByteBuffer
import java.nio.channels.FileChannel
import java.nio.charset.Charset
import java.nio.charset.CharacterCodingException
import java.nio.charset.CodingErrorAction

/**
 * Walks the chunks of a RIFF `WAVE` file (also RF64 / BW64) and reads the
 * `LIST`/`INFO` chunk (`INAM`, `IART`, `IPRD`, `IGNR`, `ICRD`, `ITRK` or else
 * `IPRT`) and an embedded ID3v2 tag in an `id3 ` / `ID3 ` chunk (the frames
 * MediaStore reads for MP3: title, artist, album, album artist, genre, year,
 * track and disc; `APIC` artwork; ReplayGain `TXXX`, as [ReplayGainTags]).
 * The audio and big frames are skipped by seeking, never read.
 *
 * Precedence: a value of the ID3 tag wins over the same value of the INFO
 * chunk (field by field). The caller puts the answer over MediaStore's and
 * MediaMetadataRetriever's values.
 *
 * INFO text has no declared encoding: UTF-8 when the bytes are valid UTF-8
 * (plain ASCII is), else Windows-1252 (Latin-1 with the printable 0x80–0x9F
 * characters); a UTF-16 byte order mark is followed. A malformed file gives
 * what was read before the fault.
 */
internal object WavTags {

    /**
     * What a WAV file holds: [text] keyed `title`, `artist`, `album`,
     * `albumArtist`, `genre`, `year` (raw, e.g. `2001-05-03`), `track` and
     * `disc` (raw, e.g. `3/12`); [gain] as [ReplayGainTags] keys it; the
     * [picture] (front cover, else the first one) when asked for.
     */
    class Tags(
        val text: Map<String, String>,
        val gain: Map<String, String>,
        val picture: ByteArray?,
    )

    /** The tags of the file on [channel]; null when it is not a WAV file. */
    fun read(channel: FileChannel, wantPicture: Boolean): Tags? =
        channel.size().let { size ->
            read(blockSource(ByteSource { pos, n -> readAt(channel, pos, n) }, size), size, wantPicture)
        }

    /** The tags of the [size] bytes of [src]; null when not a WAV file. */
    fun read(src: ByteSource, size: Long, wantPicture: Boolean): Tags? {
        val head = src.read(0, 12) ?: return null
        if (ascii(head, 0, 4) !in FORMS || ascii(head, 8, 4) != "WAVE") return null
        val info = HashMap<String, String>()
        val id3 = HashMap<String, String>()
        val gain = HashMap<String, String>()
        val pictures = Pictures(wantPicture)
        var id3Read = false
        var dataSize64 = -1L
        var pos = 12L
        var chunks = 0
        // The whole file is walked, not only the RIFF size: some writers add
        // a LIST or id3 chunk after the audio without updating that size.
        while (pos + 8 <= size && chunks++ < MAX_CHUNKS) {
            val h = src.read(pos, 8) ?: break
            val id = ascii(h, 0, 4)
            if (!isChunkId(id)) break
            var length = uint32le(h, 4)
            val body = pos + 8
            when (id) {
                // RF64 / BW64: the real sizes of the file and the audio.
                "ds64" -> if (length >= 16) src.read(body + 8, 8)?.let { dataSize64 = int64le(it, 0) }
                "data" -> if (length == 0xFFFFFFFFL && dataSize64 >= 0) length = dataSize64
                "LIST" -> if (src.read(body, 4)?.let { ascii(it, 0, 4) } == "INFO") {
                    readInfo(src, body + 4, minOf(body + length, size), info)
                }
                "id3 ", "ID3 " -> if (!id3Read) {
                    id3Read = true
                    val frames = Id3v2.Frames { frameId, frameSize, data ->
                        readId3Frame(frameId, frameSize, data, id3, gain, pictures)
                    }
                    Id3v2.read(src, body, limit = minOf(body + length, size), frames = frames)
                }
            }
            if (length < 0 || body + length > size) break
            pos = nextChunk(src, body + length, length and 1L == 1L)
        }
        return Tags(info + id3, gain, pictures.best?.bytes)
    }

    /**
     * Where the chunk after one that ends at [end] starts: an [odd] size is
     * padded to even with a zero byte, which some writers leave out (then a
     * chunk id starts at [end]).
     */
    private fun nextChunk(src: ByteSource, end: Long, odd: Boolean): Long {
        if (!odd) return end
        val unpadded = src.read(end, 4)?.let { ascii(it, 0, 4) }
        return if (unpadded != null && unpadded[0] != '\u0000' && isChunkId(unpadded)) end else end + 1
    }

    private fun isChunkId(id: String) = id.length == 4 && id.all { it.code in 0x20..0x7E }

    // LIST / INFO ----------------------------------------------------------------

    private fun readInfo(src: ByteSource, start: Long, end: Long, out: MutableMap<String, String>) {
        val byId = HashMap<String, String>()
        var pos = start
        var items = 0
        while (pos + 8 <= end && items++ < MAX_CHUNKS) {
            val h = src.read(pos, 8) ?: break
            val id = ascii(h, 0, 4)
            if (!isChunkId(id)) break
            val length = uint32le(h, 4)
            if (id in INFO_KEYS && id !in byId && length in 1..MAX_TEXT && pos + 8 + length <= end) {
                src.read(pos + 8, length.toInt())?.let { infoText(it) }?.let { byId[id] = it }
            }
            pos = nextChunk(src, pos + 8 + length, length and 1L == 1L)
        }
        for ((id, key) in INFO_KEYS) {
            val value = byId[id] ?: continue
            if (key !in out) out[key] = if (key == "genre") Id3v2.genre(value) else value
        }
    }

    /** INFO text: UTF-16 with a byte order mark, UTF-8 when valid, else Windows-1252. */
    internal fun infoText(bytes: ByteArray): String? {
        val text = when {
            bytes.size >= 2 && (bytes[0] == 0xFF.toByte() && bytes[1] == 0xFE.toByte() ||
                bytes[0] == 0xFE.toByte() && bytes[1] == 0xFF.toByte()) ->
                String(bytes, Charsets.UTF_16)
            else -> {
                val start = if (bytes.size >= 3 && bytes[0] == 0xEF.toByte() &&
                    bytes[1] == 0xBB.toByte() && bytes[2] == 0xBF.toByte()
                ) 3 else 0
                strictUtf8(bytes, start) ?: String(bytes, start, bytes.size - start, LATIN)
            }
        }
        return text.trimEnd('\u0000').trim().ifEmpty { null }
    }

    private fun strictUtf8(bytes: ByteArray, start: Int): String? = try {
        Charsets.UTF_8.newDecoder()
            .onMalformedInput(CodingErrorAction.REPORT)
            .onUnmappableCharacter(CodingErrorAction.REPORT)
            .decode(ByteBuffer.wrap(bytes, start, bytes.size - start))
            .toString()
    } catch (e: CharacterCodingException) {
        null
    }

    // id3 ------------------------------------------------------------------------

    private fun readId3Frame(
        id: String,
        size: Long,
        data: () -> ByteArray?,
        out: MutableMap<String, String>,
        gain: MutableMap<String, String>,
        pictures: Pictures,
    ) {
        val key = ID3_KEYS[id]
        when {
            key != null -> if (key !in out && size in 1..MAX_TEXT) {
                data()?.let { Id3v2.text(it) }?.let {
                    out[key] = if (key == "genre") Id3v2.genre(it) else it
                }
            }
            id == "APIC" || id == "PIC" -> if (pictures.wanted && size in 1..MAX_PICTURE) {
                data()?.let { Id3v2.picture(it, v22 = id == "PIC") }?.let { pictures.offer(it) }
            }
            else -> ReplayGainTags.readGainFrame(id, size, data, gain)
        }
    }

    /** The picture to keep: the front cover, else the first one. */
    private class Pictures(private val want: Boolean) {
        var best: Id3v2.Picture? = null
            private set

        /** False once a front cover is kept: later pictures are not read. */
        val wanted: Boolean get() = want && best?.type != FRONT_COVER

        fun offer(picture: Id3v2.Picture) {
            if (picture.bytes.isEmpty()) return
            if (best == null || picture.type == FRONT_COVER) best = picture
        }
    }

    // Constants ----------------------------------------------------------------

    /** The RIFF forms read: classic RIFF and the 64-bit RF64 / BW64. */
    private val FORMS = setOf("RIFF", "RF64", "BW64")

    /** INFO ids, in precedence order for a key (`ITRK` before `IPRT`). */
    private val INFO_KEYS = linkedMapOf(
        "INAM" to "title",
        "IART" to "artist",
        "IPRD" to "album",
        "IGNR" to "genre",
        "ICRD" to "year",
        "ITRK" to "track",
        "IPRT" to "track",
    )

    /** ID3v2.3 / v2.4 and v2.2 text frames. */
    private val ID3_KEYS = mapOf(
        "TIT2" to "title", "TT2" to "title",
        "TPE1" to "artist", "TP1" to "artist",
        "TALB" to "album", "TAL" to "album",
        "TPE2" to "albumArtist", "TP2" to "albumArtist",
        "TCON" to "genre", "TCO" to "genre",
        "TYER" to "year", "TDRC" to "year", "TYE" to "year",
        "TRCK" to "track", "TRK" to "track",
        "TPOS" to "disc", "TPA" to "disc",
    )

    private const val FRONT_COVER = 3

    /** Text longer than this is not one of the tags read. */
    private const val MAX_TEXT = 4096L

    /** Pictures larger than this are skipped. */
    private const val MAX_PICTURE = 16L * 1024 * 1024

    private const val MAX_CHUNKS = 1024

    private val LATIN: Charset = try {
        Charset.forName("windows-1252")
    } catch (e: IllegalArgumentException) {
        Charsets.ISO_8859_1
    }
}
