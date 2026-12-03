package com.invospec.offbeatmusic.library

// WI-057: the ID3v2.2–2.4 tag walker shared by [ReplayGainTags] (WI-042:
// `TXXX` frames of MP3 files and of an ID3 tag in front of FLAC) and
// [WavTags] (the `id3 ` chunk of a WAV file), and the decoders of the frames
// they read. The walker is WI-042's, moved here and opened to any frame.

import java.io.ByteArrayOutputStream
import java.nio.charset.Charset

internal object Id3v2 {

    /**
     * Told about each frame of a tag: its id, its size and a reader of its
     * data, called only when the frame is wanted (big frames are skipped by
     * seeking). The reader gives null for compressed or encrypted frames and
     * when the source ends early.
     */
    fun interface Frames {
        fun frame(id: String, size: Long, data: () -> ByteArray?)
    }

    /** A picture frame: its picture type (3 = front cover) and image bytes. */
    class Picture(val type: Int, val bytes: ByteArray)

    /**
     * Reads the ID3v2 tag at [offset] of [src], telling [frames] about each
     * frame before [limit]; returns the offset after the tag ([offset] when
     * no tag starts there).
     */
    fun read(src: ByteSource, offset: Long, limit: Long = Long.MAX_VALUE, frames: Frames): Long {
        val header = src.read(offset, 10) ?: return offset
        if (ascii(header, 0, 3) != "ID3") return offset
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
            readFrames(arraySource(plain), 0, plain.size.toLong(), major, flags, frames)
        } else {
            val framesEnd = minOf(offset + 10 + size, limit)
            readFrames(src, offset + 10, framesEnd, major, flags, frames)
        }
        return end
    }

    private fun readFrames(
        src: ByteSource,
        start: Long,
        end: Long,
        major: Int,
        tagFlags: Int,
        frames: Frames,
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
            val dataAt = pos + headerSize
            val dataFlags = frameFlags
            frames.frame(id, size) {
                if (size > Int.MAX_VALUE) {
                    null
                } else {
                    src.read(dataAt, size.toInt())?.let { frameData(it, major, dataFlags) }
                }
            }
            pos += headerSize + size
        }
    }

    /** The frame's own bytes, or null when compressed or encrypted. */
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

    // Frame decoders ------------------------------------------------------------

    private fun charset(encoding: Int): Charset? = when (encoding) {
        0 -> Charsets.ISO_8859_1
        1 -> Charsets.UTF_16
        2 -> Charsets.UTF_16BE
        3 -> Charsets.UTF_8
        else -> null
    }

    private fun isWide(encoding: Int) = encoding == 1 || encoding == 2

    /**
     * A text frame (`T???` but `TXXX`): its first non-empty value (v2.4 may
     * hold several, separated by terminators), trimmed; null for none.
     */
    fun text(data: ByteArray): String? {
        if (data.isEmpty()) return null
        val encoding = data[0].toInt()
        val charset = charset(encoding) ?: return null
        val wide = isWide(encoding)
        var from = 1
        while (from < data.size) {
            val end = terminator(data, from, wide).let { if (it < 0) data.size else it }
            val value = String(data, from, end - from, charset).trim().trimEnd('\u0000')
            if (value.isNotEmpty()) return value
            from = end + if (wide) 2 else 1
        }
        return null
    }

    /** `TXXX` (`TXX`): its description and value; null when malformed. */
    fun txxx(data: ByteArray): Pair<String, String>? {
        if (data.isEmpty()) return null
        val encoding = data[0].toInt()
        val charset = charset(encoding) ?: return null
        val wide = isWide(encoding)
        val descEnd = terminator(data, 1, wide)
        if (descEnd < 0) return null
        val description = String(data, 1, descEnd - 1, charset)
        val valueStart = descEnd + if (wide) 2 else 1
        if (valueStart > data.size) return null
        val valueEnd = terminator(data, valueStart, wide).let { if (it < 0) data.size else it }
        return description to String(data, valueStart, valueEnd - valueStart, charset)
    }

    /**
     * `APIC` (v2.3 / v2.4: encoding, MIME type, picture type, description,
     * image) or, when [v22], `PIC` (encoding, 3-letter format, picture type,
     * description, image); null when malformed or empty.
     */
    fun picture(data: ByteArray, v22: Boolean): Picture? {
        if (data.size < 4) return null
        val encoding = data[0].toInt()
        if (charset(encoding) == null) return null
        val wide = isWide(encoding)
        val typeAt = if (v22) {
            4
        } else {
            val mimeEnd = terminator(data, 1, false)
            if (mimeEnd < 0) return null
            mimeEnd + 1
        }
        if (typeAt >= data.size) return null
        val type = data[typeAt].toInt() and 0xFF
        val descEnd = terminator(data, typeAt + 1, wide)
        if (descEnd < 0) return null
        val imageAt = descEnd + if (wide) 2 else 1
        if (imageAt >= data.size) return null
        return Picture(type, data.copyOfRange(imageAt, data.size))
    }

    /**
     * A genre text as players show it: ID3v1 numbers (`17`, `(17)`) become
     * their names, `(17)Rock` keeps its text, `(RX)` and `(CR)` are Remix
     * and Cover, `((` stands for `(`. Other text is kept as it is.
     */
    fun genre(text: String): String {
        val number = text.toIntOrNull() ?: NUMBER_IN_BRACKETS.find(text)?.groupValues?.get(1)?.toInt()
        if (number != null) return GENRES.getOrNull(number) ?: text
        if (text.startsWith("((")) return text.substring(1)
        val refined = REFINED.find(text) ?: return text
        val rest = refined.groupValues[2].trim()
        if (rest.isNotEmpty()) return genre(rest)
        return when (val code = refined.groupValues[1]) {
            "RX" -> "Remix"
            "CR" -> "Cover"
            else -> GENRES.getOrNull(code.toInt()) ?: text
        }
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

    private val NUMBER_IN_BRACKETS = Regex("""^\((\d+)\)$""")
    private val REFINED = Regex("""^\((\d+|RX|CR)\)(.*)$""")

    /** Unsynchronised v2.2 / v2.3 tags read into memory up to this size. */
    private const val MAX_UNSYNCHRONISED_TAG = 4 * 1024 * 1024

    /** The ID3v1 genres 0–79 (the standard list; later numbers are kept as text). */
    private val GENRES = listOf(
        "Blues", "Classic Rock", "Country", "Dance", "Disco", "Funk", "Grunge", "Hip-Hop",
        "Jazz", "Metal", "New Age", "Oldies", "Other", "Pop", "R&B", "Rap",
        "Reggae", "Rock", "Techno", "Industrial", "Alternative", "Ska", "Death Metal", "Pranks",
        "Soundtrack", "Euro-Techno", "Ambient", "Trip-Hop", "Vocal", "Jazz+Funk", "Fusion", "Trance",
        "Classical", "Instrumental", "Acid", "House", "Game", "Sound Clip", "Gospel", "Noise",
        "AlternRock", "Bass", "Soul", "Punk", "Space", "Meditative", "Instrumental Pop", "Instrumental Rock",
        "Ethnic", "Gothic", "Darkwave", "Techno-Industrial", "Electronic", "Pop-Folk", "Eurodance", "Dream",
        "Southern Rock", "Comedy", "Cult", "Gangsta", "Top 40", "Christian Rap", "Pop/Funk", "Jungle",
        "Native American", "Cabaret", "New Wave", "Psychadelic", "Rave", "Showtunes", "Trailer", "Lo-Fi",
        "Tribal", "Acid Punk", "Acid Jazz", "Polka", "Retro", "Musical", "Rock & Roll", "Hard Rock",
    )
}
