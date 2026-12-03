package com.invospec.offbeatmusic.library

// WI-057: builds audio files byte by byte for the tag reader tests: RIFF
// WAVE chunks (fmt, a short sine wave, LIST/INFO, id3), ID3v2.2–2.4 tags and
// frames, a FLAC header with a Vorbis comment block. Fictional tags only.

import java.io.ByteArrayOutputStream
import kotlin.math.PI
import kotlin.math.roundToInt
import kotlin.math.sin

internal object TagTestFiles {

    fun bytes(vararg parts: ByteArray): ByteArray =
        ByteArrayOutputStream().apply { parts.forEach { write(it) } }.toByteArray()

    fun latin1(text: String): ByteArray = text.toByteArray(Charsets.ISO_8859_1)

    fun le16(v: Int) = byteArrayOf(v.toByte(), (v shr 8).toByte())

    fun le32(v: Long) = ByteArray(4) { (v shr (8 * it)).toByte() }

    fun le64(v: Long) = ByteArray(8) { (v shr (8 * it)).toByte() }

    fun be24(v: Int) = ByteArray(3) { (v shr (8 * (2 - it))).toByte() }

    fun be32(v: Int) = ByteArray(4) { (v shr (8 * (3 - it))).toByte() }

    fun syncsafe(v: Int) = ByteArray(4) { (v shr (7 * (3 - it)) and 0x7F).toByte() }

    // RIFF WAVE ----------------------------------------------------------------

    /** A chunk: id, little-endian size, body, and the pad byte when odd (if [pad]). */
    fun chunk(id: String, body: ByteArray, pad: Boolean = true, size: Long = body.size.toLong()): ByteArray {
        val padding = if (pad && body.size % 2 == 1) byteArrayOf(0) else ByteArray(0)
        return bytes(latin1(id), le32(size), body, padding)
    }

    /** PCM, mono, 16 bit, 8 kHz. */
    fun fmt() = chunk("fmt ", bytes(le16(1), le16(1), le32(8000), le32(16000), le16(2), le16(16)))

    /** [samples] of a 440 Hz sine wave. */
    fun samples(samples: Int = 400): ByteArray = bytes(
        *Array(samples) { i -> le16((sin(2 * PI * 440 * i / 8000) * 8000).roundToInt()) },
    )

    fun audio(samples: Int = 400) = chunk("data", samples(samples))

    /** A `LIST`/`INFO` chunk; each value gets a terminating zero byte. */
    fun info(vararg items: Pair<String, ByteArray>): ByteArray = chunk(
        "LIST",
        bytes(latin1("INFO"), *items.map { (id, value) -> chunk(id, bytes(value, byteArrayOf(0))) }.toTypedArray()),
    )

    fun wav(vararg chunks: ByteArray, form: String = "RIFF", riffSize: Long? = null): ByteArray {
        val body = bytes(latin1("WAVE"), *chunks)
        return bytes(latin1(form), le32(riffSize ?: body.size.toLong()), body)
    }

    // ID3v2 --------------------------------------------------------------------

    /** An ID3v2 tag of [major] version; [unsynchronise]: `FF` → `FF 00` and the flag set. */
    fun id3(major: Int, vararg frames: ByteArray, padding: Int = 16, unsynchronise: Boolean = false): ByteArray {
        var body = bytes(*frames, ByteArray(padding))
        if (unsynchronise) body = unsynchronised(body)
        val flags = if (unsynchronise) 0x80 else 0
        return bytes(latin1("ID3"), byteArrayOf(major.toByte(), 0, flags.toByte()), syncsafe(body.size), body)
    }

    fun frame(major: Int, id: String, data: ByteArray, flags: Int = 0): ByteArray = when (major) {
        2 -> bytes(latin1(id), be24(data.size), data)
        3 -> bytes(latin1(id), be32(data.size), be32(flags).copyOfRange(2, 4), data)
        else -> bytes(latin1(id), syncsafe(data.size), be32(flags).copyOfRange(2, 4), data)
    }

    /** [text] in ID3 encoding [encoding] (0 Latin-1, 1 UTF-16 with BOM, 2 UTF-16BE, 3 UTF-8). */
    fun encoded(encoding: Int, text: String): ByteArray = when (encoding) {
        0 -> latin1(text)
        1 -> bytes(byteArrayOf(0xFF.toByte(), 0xFE.toByte()), text.toByteArray(Charsets.UTF_16LE))
        2 -> text.toByteArray(Charsets.UTF_16BE)
        else -> text.toByteArray(Charsets.UTF_8)
    }

    fun end(encoding: Int) = if (encoding == 1 || encoding == 2) byteArrayOf(0, 0) else byteArrayOf(0)

    /** A text frame's data; several [values] are separated by terminators (v2.4). */
    fun text(encoding: Int, vararg values: String): ByteArray = bytes(
        byteArrayOf(encoding.toByte()),
        *values.mapIndexed { i, v -> if (i == 0) encoded(encoding, v) else bytes(end(encoding), encoded(encoding, v)) }
            .toTypedArray(),
    )

    fun txxx(encoding: Int, description: String, value: String) = bytes(
        byteArrayOf(encoding.toByte()), encoded(encoding, description), end(encoding), encoded(encoding, value),
    )

    /** `APIC` data (v2.3 / v2.4). */
    fun apic(type: Int, image: ByteArray, encoding: Int = 0, description: String = "cover") = bytes(
        byteArrayOf(encoding.toByte()), latin1("image/jpeg"), byteArrayOf(0, type.toByte()),
        encoded(encoding, description), end(encoding), image,
    )

    /** `PIC` data (v2.2). */
    fun pic(type: Int, image: ByteArray) =
        bytes(byteArrayOf(0), latin1("JPG"), byteArrayOf(type.toByte(), 0), image)

    /** Stand-in image bytes: a JPEG start and end around [seed]-made filler. */
    fun jpeg(seed: Int, size: Int = 300) = bytes(
        byteArrayOf(0xFF.toByte(), 0xD8.toByte(), 0xFF.toByte(), 0xE0.toByte()),
        ByteArray(size) { (it * seed + 7).toByte() },
        byteArrayOf(0xFF.toByte(), 0xD9.toByte()),
    )

    fun unsynchronised(bytes: ByteArray): ByteArray {
        val out = ByteArrayOutputStream()
        for (b in bytes) {
            out.write(b.toInt())
            if (b == 0xFF.toByte()) out.write(0)
        }
        return out.toByteArray()
    }

    // MP3 / FLAC ---------------------------------------------------------------

    /** A few MPEG-1 Layer III frame headers with silence, as after an MP3's tag. */
    fun mpegFrames() = bytes(*Array(4) { bytes(byteArrayOf(0xFF.toByte(), 0xFB.toByte(), 0x90.toByte(), 0x64), ByteArray(413)) })

    /** `fLaC`, a STREAMINFO block and a last Vorbis comment block with [comments]. */
    fun flac(vararg comments: String): ByteArray {
        val vendor = "offbeat test".toByteArray(Charsets.UTF_8)
        val block = bytes(
            le32(vendor.size.toLong()), vendor, le32(comments.size.toLong()),
            *comments.map { c -> c.toByteArray(Charsets.UTF_8).let { bytes(le32(it.size.toLong()), it) } }.toTypedArray(),
        )
        return bytes(
            latin1("fLaC"),
            byteArrayOf(0), be24(34), ByteArray(34),
            byteArrayOf(0x84.toByte()), be24(block.size), block,
            ByteArray(64),
        )
    }
}
