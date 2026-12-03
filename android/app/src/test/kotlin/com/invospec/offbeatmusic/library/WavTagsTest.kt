package com.invospec.offbeatmusic.library

// WI-057: WavTags on WAV files generated in the test (TagTestFiles), written
// to a temporary folder and read through a FileChannel as the scan does.

import com.invospec.offbeatmusic.library.TagTestFiles.apic
import com.invospec.offbeatmusic.library.TagTestFiles.audio
import com.invospec.offbeatmusic.library.TagTestFiles.bytes
import com.invospec.offbeatmusic.library.TagTestFiles.chunk
import com.invospec.offbeatmusic.library.TagTestFiles.fmt
import com.invospec.offbeatmusic.library.TagTestFiles.frame
import com.invospec.offbeatmusic.library.TagTestFiles.id3
import com.invospec.offbeatmusic.library.TagTestFiles.info
import com.invospec.offbeatmusic.library.TagTestFiles.jpeg
import com.invospec.offbeatmusic.library.TagTestFiles.latin1
import com.invospec.offbeatmusic.library.TagTestFiles.le32
import com.invospec.offbeatmusic.library.TagTestFiles.le64
import com.invospec.offbeatmusic.library.TagTestFiles.mpegFrames
import com.invospec.offbeatmusic.library.TagTestFiles.pic
import com.invospec.offbeatmusic.library.TagTestFiles.samples
import com.invospec.offbeatmusic.library.TagTestFiles.text
import com.invospec.offbeatmusic.library.TagTestFiles.txxx
import com.invospec.offbeatmusic.library.TagTestFiles.wav
import java.io.FileInputStream
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder

class WavTagsTest {

    @get:Rule
    val folder = TemporaryFolder()

    private fun read(file: ByteArray, wantPicture: Boolean = true): WavTags.Tags? {
        val path = folder.newFile().apply { writeBytes(file) }
        return FileInputStream(path).use { WavTags.read(it.channel, wantPicture) }
    }

    private fun tags(file: ByteArray, wantPicture: Boolean = true): WavTags.Tags =
        read(file, wantPicture) ?: throw AssertionError("not read as a WAV file")

    private fun utf8(text: String) = text.toByteArray(Charsets.UTF_8)

    private val fullInfo = info(
        "INAM" to latin1("Glass Harbour"),
        "IART" to latin1("The Quiet Lanterns"),
        "IPRD" to latin1("Night Ferries"),
        "IGNR" to latin1("Ambient"),
        "ICRD" to latin1("2019-04-02"),
        "ITRK" to latin1("3/9"),
        "ICMT" to latin1("A comment that is not read"),
    )

    // v2.3 has no UTF-8: UTF-16 there.
    private fun fullId3(major: Int, encoding: Int = if (major == 4) 3 else 1) = id3(
        major,
        frame(major, "TIT2", text(encoding, "Low Tide Signal")),
        frame(major, "TPE1", text(encoding, "Marrow & Pine")),
        frame(major, "TALB", text(encoding, "Harbour Lights")),
        frame(major, "TPE2", text(encoding, "Various Lanterns")),
        frame(major, "TCON", text(encoding, "Drone")),
        frame(major, if (major == 4) "TDRC" else "TYER", text(encoding, "2021")),
        frame(major, "TRCK", text(encoding, "7/12")),
        frame(major, "TPOS", text(encoding, "2/2")),
    )

    // AC1 ----------------------------------------------------------------------

    @Test
    fun infoOnly() {
        val t = tags(wav(fmt(), audio(), fullInfo))
        assertEquals(
            mapOf(
                "title" to "Glass Harbour", "artist" to "The Quiet Lanterns", "album" to "Night Ferries",
                "genre" to "Ambient", "year" to "2019-04-02", "track" to "3/9",
            ),
            t.text,
        )
        assertTrue(t.gain.isEmpty())
        assertNull(t.picture)
    }

    @Test
    fun id3Only() {
        for (major in 3..4) {
            val t = tags(wav(fmt(), audio(), chunk("id3 ", fullId3(major))))
            assertEquals(
                "v2.$major",
                mapOf(
                    "title" to "Low Tide Signal", "artist" to "Marrow & Pine", "album" to "Harbour Lights",
                    "albumArtist" to "Various Lanterns", "genre" to "Drone", "year" to "2021",
                    "track" to "7/12", "disc" to "2/2",
                ),
                t.text,
            )
        }
    }

    @Test
    fun bothId3WinsFieldByField() {
        // The ID3 tag has no genre and no year: those come from INFO.
        val partial = id3(
            3,
            frame(3, "TIT2", text(0, "Low Tide Signal")),
            frame(3, "TPE1", text(0, "Marrow & Pine")),
            frame(3, "TALB", text(0, "Harbour Lights")),
            frame(3, "TRCK", text(0, "7")),
        )
        // Either order of the chunks.
        for (file in listOf(wav(fmt(), fullInfo, audio(), chunk("id3 ", partial)), wav(fmt(), chunk("id3 ", partial), audio(), fullInfo))) {
            val t = tags(file)
            assertEquals("Low Tide Signal", t.text["title"])
            assertEquals("Marrow & Pine", t.text["artist"])
            assertEquals("Harbour Lights", t.text["album"])
            assertEquals("7", t.text["track"])
            assertEquals("Ambient", t.text["genre"])
            assertEquals("2019-04-02", t.text["year"])
        }
    }

    @Test
    fun latin1InfoText() {
        val t = tags(
            wav(
                fmt(), audio(),
                info(
                    "INAM" to "Café Müller".toByteArray(Charsets.ISO_8859_1),
                    "IART" to "Søren Ålund".toByteArray(Charsets.ISO_8859_1),
                    // Windows-1252: curly quotes and a dash in 0x80–0x9F.
                    "IPRD" to byteArrayOf(0x93.toByte()) + latin1("Rain") + byteArrayOf(0x94.toByte(), 0x20, 0x96.toByte(), 0x20) + latin1("Live"),
                ),
            ),
        )
        assertEquals("Café Müller", t.text["title"])
        assertEquals("Søren Ålund", t.text["artist"])
        assertEquals("“Rain” – Live", t.text["album"])
    }

    @Test
    fun utf8InfoText() {
        val t = tags(
            wav(
                fmt(), audio(),
                info(
                    "INAM" to utf8("Café Müller"),
                    "IART" to utf8("Ólöf Sigurðardóttir"),
                    // With a byte order mark.
                    "IPRD" to byteArrayOf(0xEF.toByte(), 0xBB.toByte(), 0xBF.toByte()) + utf8("東京の夜 ☕"),
                ),
            ),
        )
        assertEquals("Café Müller", t.text["title"])
        assertEquals("Ólöf Sigurðardóttir", t.text["artist"])
        assertEquals("東京の夜 ☕", t.text["album"])
    }

    @Test
    fun plainAsciiIsNeverMojibake() {
        val plain = "Night Ferries (Part 2) - Live at 7:30 #1 & more"
        val t = tags(wav(fmt(), audio(), info("INAM" to latin1(plain))))
        assertEquals(plain, t.text["title"])
    }

    @Test
    fun utf16InfoTextWithByteOrderMark() {
        val value = byteArrayOf(0xFF.toByte(), 0xFE.toByte()) + "Ólöf".toByteArray(Charsets.UTF_16LE) + byteArrayOf(0)
        val t = tags(wav(fmt(), audio(), info("INAM" to value)))
        assertEquals("Ólöf", t.text["title"])
    }

    @Test
    fun artworkFromApic() {
        val back = jpeg(3)
        val front = jpeg(5, size = 5000)
        val file = wav(
            fmt(), audio(),
            chunk("id3 ", id3(3, frame(3, "APIC", apic(4, back)), frame(3, "APIC", apic(3, front)), frame(3, "TIT2", text(0, "Low Tide Signal")))),
        )
        val t = tags(file)
        assertArrayEquals(front, t.picture)
        assertEquals("Low Tide Signal", t.text["title"])

        // Not asked for: not read.
        assertNull(tags(file, wantPicture = false).picture)

        // No front cover: the first picture; UTF-16 description; v2.4.
        val only = wav(fmt(), audio(), chunk("id3 ", id3(4, frame(4, "APIC", apic(0, back, encoding = 1)))))
        assertArrayEquals(back, tags(only).picture)
    }

    @Test
    fun noTagsFallsBackAsToday() {
        val t = tags(wav(fmt(), audio()))
        assertTrue(t.text.isEmpty())
        assertTrue(t.gain.isEmpty())
        assertNull(t.picture)
    }

    // Beyond AC1 ---------------------------------------------------------------

    @Test
    fun notAWavFile() {
        assertNull(read(bytes(id3(3, frame(3, "TIT2", text(0, "Low Tide Signal"))), mpegFrames())))
        assertNull(read(bytes(latin1("FORM"), le32(4), latin1("AIFF"))))
        assertNull(read(latin1("RIFF")))
        assertNull(read(ByteArray(0)))
    }

    @Test
    fun replayGainFromId3Chunk() {
        val t = tags(
            wav(
                fmt(), audio(),
                chunk(
                    "id3 ",
                    id3(
                        3,
                        frame(3, "TXXX", txxx(0, "REPLAYGAIN_TRACK_GAIN", "-6.48 dB")),
                        frame(3, "TXXX", txxx(1, "replaygain_track_peak", "0.988")),
                        frame(3, "TXXX", txxx(3, "MusicBrainz Album Id", "not a gain")),
                    ),
                ),
            ),
        )
        assertEquals(mapOf("trackGain" to "-6.48 dB", "trackPeak" to "0.988"), t.gain)
    }

    @Test
    fun id3EncodingsVersionsAndChunkIds() {
        // v2.3 UTF-16 with BOM; upper-case chunk id.
        assertEquals(
            "Ólöf — Ljós",
            tags(wav(fmt(), audio(), chunk("ID3 ", id3(3, frame(3, "TIT2", text(1, "Ólöf — Ljós"))))))
                .text["title"],
        )

        // v2.4: UTF-16BE, several values (the first is kept), numeric genre.
        val v24 = tags(
            wav(
                fmt(), audio(),
                chunk(
                    "id3 ",
                    id3(
                        4,
                        frame(4, "TPE1", text(2, "Marrow & Pine", "Second Artist")),
                        frame(4, "TCON", text(3, "17", "Ambient")),
                        frame(4, "TDRC", text(3, "2021-06-30T10:00")),
                    ),
                ),
            ),
        )
        assertEquals("Marrow & Pine", v24.text["artist"])
        assertEquals("Rock", v24.text["genre"])
        assertEquals("2021-06-30T10:00", v24.text["year"])

        // v2.2 frames and picture.
        val cover = jpeg(9)
        val v22 = tags(
            wav(
                fmt(), audio(),
                chunk(
                    "id3 ",
                    id3(
                        2,
                        frame(2, "TT2", text(0, "Low Tide Signal")),
                        frame(2, "TP1", text(0, "Marrow & Pine")),
                        frame(2, "TAL", text(0, "Harbour Lights")),
                        frame(2, "TCO", text(0, "(26)")),
                        frame(2, "PIC", pic(3, cover)),
                    ),
                ),
            ),
        )
        assertEquals(
            mapOf("title" to "Low Tide Signal", "artist" to "Marrow & Pine", "album" to "Harbour Lights", "genre" to "Ambient"),
            v22.text,
        )
        assertArrayEquals(cover, v22.picture)

        // Unsynchronised v2.3 tag (UTF-16 has FF bytes).
        val unsynced = tags(
            wav(fmt(), audio(), chunk("id3 ", id3(3, frame(3, "TIT2", text(1, "Ÿes")), unsynchronise = true))),
        )
        assertEquals("Ÿes", unsynced.text["title"])
    }

    @Test
    fun genreTexts() {
        assertEquals("Rock", Id3v2.genre("17"))
        assertEquals("Rock", Id3v2.genre("(17)"))
        assertEquals("Hard Rock", Id3v2.genre("(17)Hard Rock"))
        assertEquals("Remix", Id3v2.genre("(RX)"))
        assertEquals("Cover", Id3v2.genre("(CR)"))
        assertEquals("(Live) Jazz", Id3v2.genre("((Live) Jazz"))
        assertEquals("200", Id3v2.genre("200"))
        assertEquals("Shoegaze", Id3v2.genre("Shoegaze"))
    }

    @Test
    fun infoTrackPrefersItrkOverIprt() {
        assertEquals("4", tags(wav(fmt(), audio(), info("IPRT" to latin1("9"), "ITRK" to latin1("4")))).text["track"])
        assertEquals("9", tags(wav(fmt(), audio(), info("IPRT" to latin1("9")))).text["track"])
    }

    @Test
    fun infoAfterAudioNotCountedInRiffSize() {
        // A writer that appended LIST after the audio without updating the RIFF size.
        val head = bytes(latin1("WAVE"), fmt(), audio())
        val file = bytes(latin1("RIFF"), le32(head.size.toLong()), head, fullInfo)
        assertEquals("Glass Harbour", tags(file).text["title"])
    }

    @Test
    fun oddChunksWithAndWithoutPadByte() {
        val odd = chunk("junk", ByteArray(7) { 1 })
        assertEquals("Glass Harbour", tags(wav(fmt(), odd, audio(), fullInfo)).text["title"])
        val unpadded = chunk("junk", ByteArray(7) { 1 }, pad = false)
        assertEquals("Glass Harbour", tags(wav(fmt(), unpadded, audio(), fullInfo)).text["title"])
        // Odd INFO value without its pad byte inside the list.
        val list = chunk("LIST", bytes(latin1("INFO"), chunk("INAM", latin1("Odd"), pad = false), chunk("IART", latin1("Even!!"), pad = false)))
        val t = tags(wav(fmt(), audio(), list))
        assertEquals("Odd", t.text["title"])
        assertEquals("Even!!", t.text["artist"])
    }

    @Test
    fun rf64WithLongAudio() {
        val pcm = samples(400)
        val ds64 = chunk("ds64", bytes(le64(0), le64(pcm.size.toLong()), le64(400), le32(0)))
        val data = chunk("data", pcm, size = 0xFFFFFFFFL)
        val file = wav(ds64, fmt(), data, fullInfo, form = "RF64", riffSize = 0xFFFFFFFFL)
        assertEquals("Glass Harbour", tags(file).text["title"])
    }

    @Test
    fun blockSourceGivesTheSameBytesWithFewerReads() {
        val data = ByteArray(20_000) { (it * 31 + 7).toByte() }
        var reads = 0
        val plain = arraySource(data)
        val counted = ByteSource { pos, n -> reads++; plain.read(pos, n) }
        val block = blockSource(counted, data.size.toLong(), block = 4096)
        val asks = listOf(0L to 12, 12L to 8, 20L to 16, 4090L to 10, 4100L to 8, 0L to 4, 19_990L to 10, 100L to 5000)
        for ((pos, n) in asks) {
            assertArrayEquals("$pos+$n", plain.read(pos, n), block.read(pos, n))
        }
        assertNull(block.read(19_995, 10))
        assertNull(block.read(-1, 4))
        // 0–12, 12–20, 20–36 share one read; 4090 and back to 0 need new ones.
        assertTrue("reads $reads", reads <= 6)
        // A WAV file read through it: one read for its tags.
        reads = 0
        val file = wav(fmt(), fullInfo, audio())
        val src = ByteSource { pos, n -> reads++; arraySource(file).read(pos, n) }
        val t = WavTags.read(blockSource(src, file.size.toLong()), file.size.toLong(), true)
        assertEquals("Glass Harbour", t?.text?.get("title"))
        assertEquals(1, reads)
    }

    @Test
    fun malformedFilesGiveWhatWasRead() {
        // LIST claims more bytes than the file has.
        val cut = fullInfo.copyOfRange(0, fullInfo.size - 30)
        val t = tags(wav(fmt(), audio(), cut))
        assertEquals("Glass Harbour", t.text["title"])

        // Garbage where a chunk header should be: the walk stops there.
        val garbage = bytes(byteArrayOf(0, 1, 2, 3), le32(10), ByteArray(10))
        assertTrue(tags(wav(fmt(), audio(), garbage, fullInfo)).text.isEmpty())

        // A cut ID3 tag and a frame larger than its tag.
        val id3 = fullId3(3)
        assertNotNull(read(wav(fmt(), audio(), chunk("id3 ", id3.copyOfRange(0, 40)))))
        val huge = bytes(latin1("ID3"), byteArrayOf(3, 0, 0), TagTestFiles.syncsafe(20), latin1("TIT2"), TagTestFiles.be32(1_000_000), ByteArray(12))
        assertTrue(tags(wav(fmt(), audio(), chunk("id3 ", huge))).text.isEmpty())
    }
}
