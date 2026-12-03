package com.invospec.offbeatmusic.library

// WI-057: WI-042's ReplayGain reader still reads ID3 `TXXX` frames (and the
// FLAC behind an ID3 tag) now that its ID3v2 walker is [Id3v2]. Files are
// generated in the test (TagTestFiles).

import com.invospec.offbeatmusic.library.TagTestFiles.apic
import com.invospec.offbeatmusic.library.TagTestFiles.audio
import com.invospec.offbeatmusic.library.TagTestFiles.bytes
import com.invospec.offbeatmusic.library.TagTestFiles.chunk
import com.invospec.offbeatmusic.library.TagTestFiles.flac
import com.invospec.offbeatmusic.library.TagTestFiles.fmt
import com.invospec.offbeatmusic.library.TagTestFiles.frame
import com.invospec.offbeatmusic.library.TagTestFiles.id3
import com.invospec.offbeatmusic.library.TagTestFiles.jpeg
import com.invospec.offbeatmusic.library.TagTestFiles.mpegFrames
import com.invospec.offbeatmusic.library.TagTestFiles.text
import com.invospec.offbeatmusic.library.TagTestFiles.txxx
import com.invospec.offbeatmusic.library.TagTestFiles.wav
import java.io.FileInputStream
import org.junit.Assert.assertEquals
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder

class ReplayGainTagsTest {

    @get:Rule
    val folder = TemporaryFolder()

    private fun read(file: ByteArray): Map<String, String> {
        val path = folder.newFile().apply { writeBytes(file) }
        return FileInputStream(path).use { ReplayGainTags.read(it.channel) }
    }

    @Test
    fun mp3Id3v23AfterAPicture() {
        val tag = id3(
            3,
            frame(3, "APIC", apic(3, jpeg(4, size = 20_000))),
            frame(3, "TIT2", text(0, "Low Tide Signal")),
            frame(3, "TXXX", txxx(0, "REPLAYGAIN_TRACK_GAIN", "-6.48 dB")),
            frame(3, "TXXX", txxx(0, "REPLAYGAIN_TRACK_GAIN", "+1.00 dB")),
            frame(3, "TXXX", txxx(0, "replaygain_album_peak", "0.998")),
        )
        assertEquals(mapOf("trackGain" to "-6.48 dB", "albumPeak" to "0.998"), read(bytes(tag, mpegFrames())))
    }

    @Test
    fun mp3Id3v24WithDataLengthIndicator() {
        val data = txxx(3, "REPLAYGAIN_ALBUM_GAIN", "-3.10 dB")
        val withLength = bytes(TagTestFiles.syncsafe(data.size), data)
        val tag = id3(4, frame(4, "TXXX", withLength, flags = 0x0001))
        assertEquals(mapOf("albumGain" to "-3.10 dB"), read(bytes(tag, mpegFrames())))
    }

    @Test
    fun mp3Id3v22AndUnsynchronisedUtf16() {
        assertEquals(
            mapOf("trackPeak" to "0.5"),
            read(bytes(id3(2, frame(2, "TXX", txxx(0, "REPLAYGAIN_TRACK_PEAK", "0.5"))), mpegFrames())),
        )
        val unsynced = id3(
            3,
            frame(3, "PRIV", byteArrayOf(0xFF.toByte(), 0xE0.toByte(), 1, 2)),
            frame(3, "TXXX", txxx(1, "REPLAYGAIN_ALBUM_GAIN", "-3.10 dB")),
            unsynchronise = true,
        )
        assertEquals(mapOf("albumGain" to "-3.10 dB"), read(bytes(unsynced, mpegFrames())))
    }

    @Test
    fun flacBehindAnId3Tag() {
        val file = bytes(
            id3(3, frame(3, "TIT2", text(0, "Low Tide Signal"))),
            flac("TITLE=Low Tide Signal", "REPLAYGAIN_TRACK_GAIN=-2.00 dB", "R128_TRACK_GAIN=-512"),
        )
        assertEquals(mapOf("trackGain" to "-2.00 dB", "r128TrackGain" to "-512"), read(file))
    }

    @Test
    fun wavAndUntaggedFilesGiveNothingHere() {
        // WAV gain is read by WavTags (the id3 chunk), not here.
        val tagged = wav(fmt(), audio(), chunk("id3 ", id3(3, frame(3, "TXXX", txxx(0, "REPLAYGAIN_TRACK_GAIN", "-1 dB")))))
        assertEquals(emptyMap<String, String>(), read(tagged))
        assertEquals(emptyMap<String, String>(), read(mpegFrames()))
    }
}
