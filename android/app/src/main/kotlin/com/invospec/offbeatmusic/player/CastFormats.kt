package com.invospec.offbeatmusic.player

// WI-062 (ADR-013): which songs the Default Media Receiver plays. Plain
// Kotlin, tested on the JVM (CastFormatsTest).

/** What the receiver is told a file is, or that it cannot play it. */
data class CastFormat(val contentType: String, val castable: Boolean)

object CastFormats {
    /** File types the receiver plays whatever is inside. */
    private val PLAYABLE = mapOf(
        "audio/mpeg" to "audio/mpeg",
        "audio/mp3" to "audio/mpeg",
        "audio/mpeg3" to "audio/mpeg",
        "audio/x-mpeg" to "audio/mpeg",
        "audio/flac" to "audio/flac",
        "audio/x-flac" to "audio/flac",
        "audio/ogg" to "audio/ogg",
        "application/ogg" to "audio/ogg",
        "audio/vorbis" to "audio/ogg",
        "audio/opus" to "audio/ogg",
        "audio/x-opus+ogg" to "audio/ogg",
        "audio/wav" to "audio/wav",
        "audio/x-wav" to "audio/wav",
        "audio/wave" to "audio/wav",
        "audio/vnd.wave" to "audio/wav",
        "audio/aac" to "audio/aac",
        "audio/aacp" to "audio/aac",
        "audio/aac-adts" to "audio/aac",
        "audio/x-aac" to "audio/aac",
        "audio/webm" to "audio/webm",
    )

    /** MP4-family files: AAC inside plays, ALAC (or AMR) does not. */
    private val MP4 = setOf(
        "audio/mp4",
        "audio/x-m4a",
        "audio/m4a",
        "audio/mp4a-latm",
        "audio/3gpp",
        "video/mp4",
    )

    /** Codecs (MediaExtractor's track MIME) the receiver decodes in MP4. */
    private val MP4_CODECS = setOf("audio/mp4a-latm", "audio/mpeg", "audio/flac", "audio/opus")

    /** Whether [mimeType] is an MP4-family file whose codec must be read. */
    fun needsCodec(mimeType: String?): Boolean = mimeType?.lowercase() in MP4

    /**
     * The format of a file of [mimeType] (MediaStore's); for MP4-family
     * files [codec] is the audio track's MIME (null when unread: then it is
     * not cast). Anything else (WMA, AIFF, AMR, APE, MIDI…) is not castable.
     */
    fun of(mimeType: String?, codec: String?): CastFormat {
        val type = mimeType?.lowercase()?.substringBefore(';')?.trim()
        PLAYABLE[type]?.let { return CastFormat(it, true) }
        if (type in MP4) {
            return CastFormat("audio/mp4", codec?.lowercase() in MP4_CODECS)
        }
        return CastFormat(type ?: "application/octet-stream", false)
    }

    /** An image's MIME type from its first bytes (JPEG, PNG, WebP), or null. */
    fun imageType(head: ByteArray): String? = when {
        head.size >= 3 && head[0] == 0xFF.toByte() && head[1] == 0xD8.toByte() && head[2] == 0xFF.toByte() -> "image/jpeg"
        head.size >= 8 && head[0] == 0x89.toByte() && head[1] == 'P'.code.toByte() &&
            head[2] == 'N'.code.toByte() && head[3] == 'G'.code.toByte() -> "image/png"
        head.size >= 12 && String(head, 0, 4, Charsets.ISO_8859_1) == "RIFF" &&
            String(head, 8, 4, Charsets.ISO_8859_1) == "WEBP" -> "image/webp"
        else -> null
    }
}
