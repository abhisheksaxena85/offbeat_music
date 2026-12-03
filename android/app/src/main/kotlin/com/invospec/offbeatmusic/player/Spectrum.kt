package com.invospec.offbeatmusic.player

// WI-059 (ADR-011): the visualizer's spectrum, made from the file instead
// of the live `Visualizer` (which needs the microphone permission). Plain
// Kotlin, no Android classes, so the JVM unit tests (src/test) can run it on
// generated tones. `WaveformPlugin` feeds it the decoded PCM.

import java.io.File
import java.nio.ByteBuffer
import java.nio.ByteOrder
import kotlin.math.PI
import kotlin.math.cos
import kotlin.math.ln
import kotlin.math.log10
import kotlin.math.max
import kotlin.math.min
import kotlin.math.pow
import kotlin.math.roundToInt
import kotlin.math.sin
import kotlin.math.sqrt

/**
 * Builds a track's spectrum from its mono PCM, given in order with [add]:
 * [Spectrum.FPS] frames per second, frame k covering k/20 s to (k+1)/20 s
 * and measured by an FFT (Hann window, [fftSize] samples) centred on that
 * span; each frame folded into [Spectrum.BANDS] log-spaced bands from
 * [Spectrum.LOW_HZ] to [Spectrum.HIGH_HZ] (a band's value is its loudest
 * bin; a band no bin falls in, at the bottom where bands are narrower than
 * a bin, takes the magnitude interpolated between the two bins around its
 * centre). [finish]
 * scales the track: the loudest band of the track is 255, and
 * [Spectrum.RANGE_DB] below it is 0; silence is 0.
 *
 * Memory: the samples of about one window, and one float per band and
 * frame (≈ 115 KB for 5 minutes).
 */
class SpectrumBuilder(val sampleRate: Int) {

    init {
        require(sampleRate > 0) { "sampleRate must be positive" }
    }

    /** 2048 up to 48 kHz, 4096 up to 96 kHz…: about 43 ms whatever the rate. */
    val fftSize: Int = run {
        var n = Spectrum.MIN_FFT
        while (n.toLong() * 48_000 < Spectrum.MIN_FFT.toLong() * sampleRate) n *= 2
        n
    }

    private val fft = Fft(fftSize)
    private val hann = FloatArray(fftSize) { (0.5 - 0.5 * cos(2 * PI * it / fftSize)).toFloat() }

    /** Amplitude of a full-scale sine in the bin it falls in. */
    private val windowGain = hann.sum() / 2

    /**
     * For each band, the bins it takes, as [first, last] (inclusive); for a
     * band no bin falls in, last < first and [bandCentreBin] is used.
     */
    private val bandBins: Array<IntArray> = run {
        val binHz = sampleRate.toDouble() / fftSize
        val lastBin = fftSize / 2 - 1
        Array(Spectrum.BANDS) { b ->
            val first = min(kotlin.math.ceil(Spectrum.edgeHz(b) / binHz).toInt(), lastBin)
            val last = min(kotlin.math.ceil(Spectrum.edgeHz(b + 1) / binHz).toInt() - 1, lastBin)
            intArrayOf(first, last)
        }
    }

    /** Each band's centre (geometric), in bins. */
    private val bandCentreBin = FloatArray(Spectrum.BANDS) { b ->
        val centre = sqrt(Spectrum.edgeHz(b) * Spectrum.edgeHz(b + 1)) / (sampleRate.toDouble() / fftSize)
        min(centre, fftSize / 2 - 1.0).toFloat()
    }

    // Samples from absolute index `bufferStart` on.
    private var buffer = FloatArray(fftSize * 4)
    private var bufferStart = 0L
    private var bufferLength = 0
    private var received = 0L

    private val re = FloatArray(fftSize)
    private val im = FloatArray(fftSize)

    // One float per band and frame, in dB (or -inf for silence).
    private var levels = FloatArray(Spectrum.BANDS * 1024)
    private var frames = 0

    /** Frame [k]'s window starts at this sample (may be negative). */
    private fun windowStart(k: Int): Long =
        (k * 2L + 1) * sampleRate / (2L * Spectrum.FPS) - fftSize / 2

    /** Adds [count] mono samples (-1–1) from [samples], in track order. */
    fun add(samples: FloatArray, count: Int = samples.size) {
        var from = 0
        while (from < count) {
            if (bufferLength == buffer.size) compact()
            val n = min(count - from, buffer.size - bufferLength)
            System.arraycopy(samples, from, buffer, bufferLength, n)
            bufferLength += n
            received += n
            from += n
            // Every frame whose window has all its samples.
            while (windowStart(frames) + fftSize <= received) measure()
        }
    }

    /** The finished spectrum: frames for every started 1/20 s of the PCM. */
    fun finish(): Spectrum {
        val count = ((received * Spectrum.FPS + sampleRate - 1) / sampleRate).toInt()
        while (frames < count) measure() // Windows past the end read zeros.
        var peak = Float.NEGATIVE_INFINITY
        for (i in 0 until frames * Spectrum.BANDS) peak = max(peak, levels[i])
        val bytes = ByteArray(count * Spectrum.BANDS)
        if (peak > Spectrum.SILENCE_DB) {
            val floor = peak - Spectrum.RANGE_DB
            for (i in bytes.indices) {
                val v = (levels[i] - floor) / Spectrum.RANGE_DB
                bytes[i] = (v.coerceIn(0f, 1f) * 255).roundToInt().toByte()
            }
        }
        return Spectrum(count, bytes)
    }

    /** Drops the samples no later frame needs, making room in [buffer]. */
    private fun compact() {
        val keepFrom = max(bufferStart, windowStart(frames)).coerceAtMost(received)
        val drop = (keepFrom - bufferStart).toInt()
        if (drop > 0) {
            System.arraycopy(buffer, drop, buffer, 0, bufferLength - drop)
            bufferLength -= drop
            bufferStart = keepFrom
        }
        if (bufferLength == buffer.size) buffer = buffer.copyOf(buffer.size * 2)
    }

    /** Measures the next frame from the buffered samples (zeros outside). */
    private fun measure() {
        val start = windowStart(frames)
        for (i in 0 until fftSize) {
            val at = start + i - bufferStart
            val s = if (at in 0 until bufferLength) buffer[at.toInt()] else 0f
            re[i] = s * hann[i]
            im[i] = 0f
        }
        fft.transform(re, im)
        if ((frames + 1) * Spectrum.BANDS > levels.size) levels = levels.copyOf(levels.size * 2)
        val base = frames * Spectrum.BANDS
        for (b in 0 until Spectrum.BANDS) {
            val bins = bandBins[b]
            val magnitude = if (bins[1] >= bins[0]) {
                var power = 0f
                for (k in bins[0]..bins[1]) power = max(power, re[k] * re[k] + im[k] * im[k])
                sqrt(power)
            } else {
                val at = bandCentreBin[b]
                val k = at.toInt()
                val t = at - k
                sqrt(re[k] * re[k] + im[k] * im[k]) * (1 - t) +
                    sqrt(re[k + 1] * re[k + 1] + im[k + 1] * im[k + 1]) * t
            }
            val amplitude = magnitude / windowGain
            levels[base + b] = if (amplitude > 0f) {
                (20 * log10(amplitude.toDouble())).toFloat()
            } else {
                Float.NEGATIVE_INFINITY
            }
        }
        frames++
    }
}

/**
 * A track's spectrum: [frameCount] frames of [BANDS] bytes (0–255), frame
 * after frame, low band first.
 */
class Spectrum(val frameCount: Int, val values: ByteArray) {

    init {
        require(values.size == frameCount * BANDS) { "values must be frameCount × $BANDS" }
    }

    /** Band [band] of frame [frame], 0–255. */
    fun value(frame: Int, band: Int): Int = values[frame * BANDS + band].toInt() and 0xFF

    /**
     * The file (format [VERSION], little-endian):
     * `"OBSP"` · version (u8) · bands (u8) · frames per second (u8) · 0 (u8)
     * · frame count (u32) · frame count × bands bytes. A reader refuses any
     * other magic or version, so changing the format (bumping [VERSION])
     * makes old files be made again.
     */
    fun encode(): ByteArray {
        val out = ByteBuffer.allocate(HEADER + values.size).order(ByteOrder.LITTLE_ENDIAN)
        out.put(MAGIC)
        out.put(VERSION.toByte()).put(BANDS.toByte()).put(FPS.toByte()).put(0)
        out.putInt(frameCount)
        out.put(values)
        return out.array()
    }

    /** Writes [encode] to [file] through a `.part` file renamed over it. */
    fun writeTo(file: File) {
        file.parentFile?.mkdirs()
        val part = File(file.path + ".part")
        part.writeBytes(encode())
        if (!part.renameTo(file)) {
            part.delete()
            throw java.io.IOException("cannot write $file")
        }
    }

    companion object {
        const val VERSION = 1
        const val BANDS = 24
        const val FPS = 20
        const val LOW_HZ = 40.0
        const val HIGH_HZ = 16_000.0

        /** Loudness range shown, below the track's loudest band. */
        const val RANGE_DB = 60f

        /** At or below this the whole track counts as silence. */
        const val SILENCE_DB = -120f

        const val MIN_FFT = 2048
        const val HEADER = 12
        private val MAGIC = byteArrayOf('O'.code.toByte(), 'B'.code.toByte(), 'S'.code.toByte(), 'P'.code.toByte())

        /** Lower edge of band [b] (and upper edge of band b − 1), in Hz. */
        fun edgeHz(b: Int): Double = LOW_HZ * (HIGH_HZ / LOW_HZ).pow(b.toDouble() / BANDS)

        /** The band [hz] falls in, or -1 outside [LOW_HZ]–[HIGH_HZ]. */
        fun bandOf(hz: Double): Int {
            if (hz < LOW_HZ || hz >= HIGH_HZ) return -1
            return min(BANDS - 1, (ln(hz / LOW_HZ) / ln(HIGH_HZ / LOW_HZ) * BANDS).toInt())
        }

        /** Reads [encode]'s bytes; null for another magic, version or size. */
        fun decode(bytes: ByteArray): Spectrum? {
            if (bytes.size < HEADER) return null
            val buffer = ByteBuffer.wrap(bytes).order(ByteOrder.LITTLE_ENDIAN)
            for (m in MAGIC) if (buffer.get() != m) return null
            if (buffer.get().toInt() != VERSION) return null
            if (buffer.get().toInt() != BANDS || buffer.get().toInt() != FPS) return null
            buffer.get()
            val count = buffer.getInt()
            if (count < 0 || bytes.size.toLong() != HEADER + count.toLong() * BANDS) return null
            return Spectrum(count, bytes.copyOfRange(HEADER, bytes.size))
        }
    }
}

/** In-place radix-2 FFT of [size] (a power of two) complex values. */
internal class Fft(private val size: Int) {
    private val cosTable = FloatArray(size / 2) { cos(2 * PI * it / size).toFloat() }
    private val sinTable = FloatArray(size / 2) { sin(2 * PI * it / size).toFloat() }
    private val reversed = IntArray(size)

    init {
        require(size >= 2 && size and (size - 1) == 0) { "size must be a power of two" }
        val bits = Integer.numberOfTrailingZeros(size)
        for (i in 0 until size) reversed[i] = Integer.reverse(i) ushr (32 - bits)
    }

    fun transform(re: FloatArray, im: FloatArray) {
        for (i in 0 until size) {
            val j = reversed[i]
            if (j > i) {
                var t = re[i]; re[i] = re[j]; re[j] = t
                t = im[i]; im[i] = im[j]; im[j] = t
            }
        }
        var half = 1
        while (half < size) {
            val step = size / (half * 2)
            var start = 0
            while (start < size) {
                var k = 0
                for (j in start until start + half) {
                    val wr = cosTable[k]
                    val wi = -sinTable[k]
                    val l = j + half
                    val tr = wr * re[l] - wi * im[l]
                    val ti = wr * im[l] + wi * re[l]
                    re[l] = re[j] - tr
                    im[l] = im[j] - ti
                    re[j] += tr
                    im[j] += ti
                    k += step
                }
                start += half * 2
            }
            half *= 2
        }
    }
}
