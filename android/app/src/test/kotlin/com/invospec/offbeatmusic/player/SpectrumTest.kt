package com.invospec.offbeatmusic.player

// WI-059: the visualizer's spectrum (Spectrum.kt) on generated tones.

import java.io.File
import kotlin.math.PI
import kotlin.math.sin
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder

class SpectrumTest {

    @get:Rule
    val folder = TemporaryFolder()

    /** [seconds] of a sine at [hz] (amplitude [amplitude]) at [rate]. */
    private fun sine(hz: Double, seconds: Double, rate: Int, amplitude: Double = 0.5) =
        FloatArray((seconds * rate).toInt()) { (amplitude * sin(2 * PI * hz * it / rate)).toFloat() }

    /** Builds a spectrum from [samples], given in chunks of [chunk]. */
    private fun build(samples: FloatArray, rate: Int, chunk: Int = 1152): Spectrum {
        val builder = SpectrumBuilder(rate)
        var at = 0
        while (at < samples.size) {
            val n = minOf(chunk, samples.size - at)
            builder.add(samples.copyOfRange(at, at + n), n)
            at += n
        }
        return builder.finish()
    }

    private fun loudestBand(spectrum: Spectrum, frame: Int) =
        (0 until Spectrum.BANDS).maxBy { spectrum.value(frame, it) }

    @Test
    fun bandsAreLogSpacedFrom40HzTo16kHz() {
        assertEquals(40.0, Spectrum.edgeHz(0), 1e-9)
        assertEquals(16_000.0, Spectrum.edgeHz(Spectrum.BANDS), 1e-6)
        assertEquals(800.0, Spectrum.edgeHz(12), 1e-6)
        assertEquals(12, Spectrum.bandOf(1000.0))
        assertEquals(0, Spectrum.bandOf(40.0))
        assertEquals(23, Spectrum.bandOf(15_999.0))
        assertEquals(-1, Spectrum.bandOf(39.0))
        assertEquals(-1, Spectrum.bandOf(16_000.0))
    }

    @Test
    fun aOneKilohertzSinePutsItsEnergyInItsBand() {
        for (rate in intArrayOf(44_100, 48_000, 96_000)) {
            val spectrum = build(sine(1000.0, 2.0, rate), rate)
            val band = Spectrum.bandOf(1000.0)
            // Every frame whose window is all inside the tone.
            for (frame in 1 until spectrum.frameCount - 1) {
                assertEquals("rate $rate frame $frame", band, loudestBand(spectrum, frame))
                assertEquals("rate $rate frame $frame", 255, spectrum.value(frame, band))
                for (other in 0 until Spectrum.BANDS) {
                    if (other < band - 1 || other > band + 1) {
                        assertTrue(
                            "rate $rate frame $frame band $other: ${spectrum.value(frame, other)}",
                            spectrum.value(frame, other) < 64,
                        )
                    }
                }
            }
        }
    }

    @Test
    fun eachBandFindsItsOwnTone() {
        val rate = 44_100
        val binHz = rate / 2048.0
        for (band in 0 until Spectrum.BANDS) {
            val lo = Spectrum.edgeHz(band)
            val hi = Spectrum.edgeHz(band + 1)
            val hz = kotlin.math.sqrt(lo * hi)
            val spectrum = build(sine(hz, 0.5, rate), rate)
            val frame = spectrum.frameCount / 2
            val loudest = loudestBand(spectrum, frame)
            if (hi - lo >= binHz) {
                assertEquals("tone $hz Hz", band, loudest)
            } else {
                // Narrower than a 2048-point bin (the bottom bands): the
                // FFT cannot part it from its neighbours, but it shows.
                assertTrue("tone $hz Hz: loudest $loudest", loudest in band - 1..band + 1)
                assertTrue("tone $hz Hz", spectrum.value(frame, band) >= 250)
            }
        }
    }

    @Test
    fun aTrackIsScaledToItsOwnPeak() {
        val rate = 44_100
        val quiet = build(sine(1000.0, 1.0, rate, amplitude = 0.01), rate)
        val loud = build(sine(1000.0, 1.0, rate, amplitude = 0.9), rate)
        val band = Spectrum.bandOf(1000.0)
        assertEquals(255, quiet.value(10, band))
        assertEquals(255, loud.value(10, band))
    }

    @Test
    fun silenceGivesZeros() {
        val spectrum = build(FloatArray(44_100 * 3), 44_100)
        assertEquals(60, spectrum.frameCount)
        assertTrue(spectrum.values.all { it == 0.toByte() })
    }

    @Test
    fun silenceAfterATuneGivesZeros() {
        val rate = 44_100
        val samples = sine(1000.0, 2.0, rate) + FloatArray(rate * 2)
        val spectrum = build(samples, rate)
        // Frames whose window is past the tone's end.
        for (frame in 42 until spectrum.frameCount) {
            for (band in 0 until Spectrum.BANDS) assertEquals(0, spectrum.value(frame, band))
        }
    }

    @Test
    fun frameCountIsTheDurationTimesTwenty() {
        for (rate in intArrayOf(8_000, 22_050, 44_100, 48_000, 96_000, 192_000)) {
            assertEquals("rate $rate", 60, build(FloatArray(rate * 3), rate).frameCount)
            assertEquals("rate $rate", 6000, build(FloatArray(rate * 300), rate, chunk = 4096).frameCount)
            // A started twentieth of a second counts.
            assertEquals("rate $rate", 51, build(FloatArray(rate * 251 / 100), rate).frameCount)
        }
        assertEquals(0, SpectrumBuilder(44_100).finish().frameCount)
    }

    @Test
    fun chunkSizeDoesNotChangeTheSpectrum() {
        val rate = 44_100
        val samples = sine(440.0, 1.5, rate) + sine(5000.0, 1.5, rate, amplitude = 0.2)
        val whole = build(samples, rate, chunk = samples.size)
        for (chunk in intArrayOf(1, 333, 1152, 4096, 20_000)) {
            assertArrayEquals("chunk $chunk", whole.values, build(samples, rate, chunk).values)
        }
    }

    @Test
    fun fftSizeGrowsWithTheSampleRate() {
        assertEquals(2048, SpectrumBuilder(44_100).fftSize)
        assertEquals(2048, SpectrumBuilder(48_000).fftSize)
        assertEquals(4096, SpectrumBuilder(96_000).fftSize)
        assertEquals(8192, SpectrumBuilder(192_000).fftSize)
    }

    @Test
    fun fileRoundTrips() {
        val rate = 44_100
        val spectrum = build(sine(1000.0, 1.0, rate), rate)
        val file = File(folder.root, "spectra/track_1")
        spectrum.writeTo(file)
        assertFalse(File(file.path + ".part").exists())
        val bytes = file.readBytes()
        assertEquals(Spectrum.HEADER + 20 * Spectrum.BANDS, bytes.size)
        assertEquals("OBSP", String(bytes, 0, 4, Charsets.US_ASCII))
        assertEquals(Spectrum.VERSION, bytes[4].toInt())
        assertEquals(Spectrum.BANDS, bytes[5].toInt())
        assertEquals(Spectrum.FPS, bytes[6].toInt())
        assertEquals(20, bytes[8].toInt()) // Frame count, little-endian.
        val read = Spectrum.decode(bytes)
        assertNotNull(read)
        assertEquals(spectrum.frameCount, read!!.frameCount)
        assertArrayEquals(spectrum.values, read.values)
    }

    @Test
    fun otherVersionsAndBrokenFilesAreRefused() {
        val bytes = build(sine(1000.0, 1.0, 44_100), 44_100).encode()
        assertNull(Spectrum.decode(bytes.copyOf().also { it[4] = (Spectrum.VERSION + 1).toByte() }))
        assertNull(Spectrum.decode(bytes.copyOf().also { it[0] = 'X'.code.toByte() }))
        assertNull(Spectrum.decode(bytes.copyOf().also { it[5] = 12 }))
        assertNull(Spectrum.decode(bytes.copyOf(bytes.size - 1)))
        assertNull(Spectrum.decode(bytes.copyOf(Spectrum.HEADER - 1)))
        assertNotNull(Spectrum.decode(bytes))
    }
}
