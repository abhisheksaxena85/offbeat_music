package com.invospec.offbeatmusic.player

// WI-062: which songs the Default Media Receiver is sent (AC1: a song it
// cannot play is skipped with a message, never silently).

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class CastFormatsTest {

    @Test
    fun `common formats play whatever is inside`() {
        assertEquals(CastFormat("audio/mpeg", true), CastFormats.of("audio/mpeg", null))
        assertEquals(CastFormat("audio/flac", true), CastFormats.of("audio/x-flac", null))
        assertEquals(CastFormat("audio/ogg", true), CastFormats.of("application/ogg", null))
        assertEquals(CastFormat("audio/ogg", true), CastFormats.of("audio/opus", null))
        assertEquals(CastFormat("audio/wav", true), CastFormats.of("audio/x-wav", null))
        assertEquals(CastFormat("audio/aac", true), CastFormats.of("audio/aac", null))
        assertTrue(CastFormats.of("AUDIO/MPEG", null).castable)
    }

    @Test
    fun `mp4 files depend on their codec`() {
        assertTrue(CastFormats.needsCodec("audio/mp4"))
        assertTrue(CastFormats.needsCodec("audio/x-m4a"))
        assertFalse(CastFormats.needsCodec("audio/mpeg"))
        assertEquals(CastFormat("audio/mp4", true), CastFormats.of("audio/mp4", "audio/mp4a-latm"))
        assertEquals(CastFormat("audio/mp4", false), CastFormats.of("audio/mp4", "audio/alac"))
        assertFalse(CastFormats.of("audio/3gpp", "audio/3gpp").castable)
        assertFalse(CastFormats.of("audio/x-m4a", null).castable)
    }

    @Test
    fun `other formats are not cast`() {
        assertFalse(CastFormats.of("audio/x-ms-wma", null).castable)
        assertFalse(CastFormats.of("audio/x-aiff", null).castable)
        assertFalse(CastFormats.of("audio/amr", null).castable)
        assertFalse(CastFormats.of(null, null).castable)
    }

    @Test
    fun `pictures by their first bytes`() {
        val jpeg = byteArrayOf(0xFF.toByte(), 0xD8.toByte(), 0xFF.toByte(), 0xE0.toByte())
        val png = byteArrayOf(0x89.toByte(), 'P'.code.toByte(), 'N'.code.toByte(), 'G'.code.toByte(), 13, 10, 26, 10)
        val webp = "RIFF\u0000\u0000\u0000\u0000WEBP".toByteArray(Charsets.ISO_8859_1)
        assertEquals("image/jpeg", CastFormats.imageType(jpeg))
        assertEquals("image/png", CastFormats.imageType(png))
        assertEquals("image/webp", CastFormats.imageType(webp))
        assertNull(CastFormats.imageType("GIF89a".toByteArray()))
        assertNull(CastFormats.imageType(ByteArray(0)))
    }
}
