package com.invospec.offbeatmusic.player

// WI-036 (owner instruction 2026-12-02: recommended option taken): Studio's
// waveform seek on Now Playing. Decodes a track with the platform's own
// decoders (MediaExtractor + MediaCodec) on one worker thread, never on the
// main thread, and answers its loudness over time. Read only. The protocol
// is documented on `ChannelWaveformSource` (Dart).
//
// WI-059 (ADR-011): the same decoding, run through the whole track, makes
// the visualizer's spectrum (`Spectrum.kt`) on a second worker, so a long
// spectrum never holds up a waveform. `spectrum({uri: String, path:
// String})` → `{frames: int, ms: int}`: writes the spectrum file to `path`
// (through `path.part`); errors as for `levels`, and `cancelled` when
// `cancelSpectrum()` stopped it (before or while it ran).

import android.content.Context
import android.media.AudioFormat
import android.media.MediaCodec
import android.media.MediaExtractor
import android.media.MediaFormat
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.nio.ByteBuffer
import java.nio.ByteOrder
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors
import java.util.concurrent.Future
import java.util.concurrent.RejectedExecutionException
import java.util.concurrent.atomic.AtomicBoolean
import kotlin.math.max
import kotlin.math.min
import kotlin.math.sqrt

/** Channel `offbeat/waveform`; added to the engine by `MainActivity`. */
class WaveformPlugin : FlutterPlugin, MethodChannel.MethodCallHandler {

    private var channel: MethodChannel? = null
    private var context: Context? = null

    // One worker: waveforms are made one after another, off the main thread.
    private var worker: ExecutorService? = null

    // WI-059: spectra are made one after another on their own worker; the
    // ones asked for and not answered yet, so `cancelSpectrum` can stop them.
    private var spectrumWorker: ExecutorService? = null
    private val spectrumJobs = mutableListOf<SpectrumJob>()

    /** A `spectrum` call: answered once, by its work or by a cancel. */
    private inner class SpectrumJob(private val result: MethodChannel.Result) {
        private val answered = AtomicBoolean(false)
        var future: Future<*>? = null

        fun answer(reply: (MethodChannel.Result) -> Unit) {
            if (answered.compareAndSet(false, true)) {
                mainThread.post {
                    spectrumJobs.remove(this)
                    reply(result)
                }
            }
        }
    }
    private val mainThread = Handler(Looper.getMainLooper())

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        context = binding.applicationContext
        worker = Executors.newSingleThreadExecutor()
        spectrumWorker = Executors.newSingleThreadExecutor()
        channel = MethodChannel(binding.binaryMessenger, CHANNEL).also {
            it.setMethodCallHandler(this)
        }
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel?.setMethodCallHandler(null)
        channel = null
        worker?.shutdownNow()
        worker = null
        spectrumWorker?.shutdownNow()
        spectrumWorker = null
        spectrumJobs.clear()
        context = null
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "levels" -> {
                val uri = call.argument<String>("uri")
                val count = call.argument<Int>("count")
                val appContext = context
                val executor = worker
                if (uri == null || count == null || count <= 0 || count > MAX_COUNT) {
                    result.error("badArguments", "levels needs uri and 1–$MAX_COUNT levels", null)
                } else if (appContext == null || executor == null) {
                    result.error("detached", "the plugin is not attached", null)
                } else {
                    try {
                        executor.execute {
                            val started = SystemClock.elapsedRealtime()
                            try {
                                val levels = levelsOf(appContext, Uri.parse(uri), count)
                                val ms = SystemClock.elapsedRealtime() - started
                                mainThread.post {
                                    result.success(mapOf("levels" to levels, "ms" to ms))
                                }
                            } catch (e: Exception) {
                                mainThread.post {
                                    result.error("decodeFailed", e.toString(), null)
                                }
                            }
                        }
                    } catch (e: RejectedExecutionException) {
                        result.error("detached", "the plugin is shutting down", null)
                    }
                }
            }
            "spectrum" -> {
                val uri = call.argument<String>("uri")
                val path = call.argument<String>("path")
                val appContext = context
                val executor = spectrumWorker
                if (uri == null || path.isNullOrEmpty()) {
                    result.error("badArguments", "spectrum needs uri and path", null)
                } else if (appContext == null || executor == null) {
                    result.error("detached", "the plugin is not attached", null)
                } else {
                    val job = SpectrumJob(result)
                    try {
                        spectrumJobs.add(job)
                        job.future = executor.submit {
                            val started = SystemClock.elapsedRealtime()
                            try {
                                val frames = spectrumOf(appContext, Uri.parse(uri), File(path))
                                val ms = SystemClock.elapsedRealtime() - started
                                job.answer { it.success(mapOf("frames" to frames, "ms" to ms)) }
                            } catch (e: InterruptedException) {
                                job.answer { it.error("cancelled", "spectrum cancelled", null) }
                            } catch (e: Exception) {
                                if (Thread.currentThread().isInterrupted) {
                                    job.answer { it.error("cancelled", "spectrum cancelled", null) }
                                } else {
                                    job.answer { it.error("decodeFailed", e.toString(), null) }
                                }
                            }
                        }
                    } catch (e: RejectedExecutionException) {
                        spectrumJobs.remove(job)
                        result.error("detached", "the plugin is shutting down", null)
                    }
                }
            }
            "cancelSpectrum" -> {
                // Stops every spectrum asked for: queued ones never start, the
                // running one stops at its next buffer; each answers
                // `cancelled`.
                for (job in spectrumJobs.toList()) {
                    job.future?.cancel(true)
                    job.answer { it.error("cancelled", "spectrum cancelled", null) }
                }
                result.success(null)
            }
            else -> result.notImplemented()
        }
    }

    /**
     * [count] levels from the start of [uri]'s first audio track to its end:
     * the RMS (all channels, as a fraction of full scale, 0–1) of a short
     * window in the middle of each share of the track's length; a window no
     * sample falls in answers 0.
     *
     * Measured on the API 37 emulator (WI-036): every buffer that goes
     * through MediaCodec is a round trip to the media codec process (about
     * 1.4 ms), so decoding is kept to the windows:
     * - PCM the extractor already gives (`audio/raw`: FLAC and WAV, which
     *   Android's extractors decode themselves) is read straight from the
     *   extractor, one [RAW_WINDOW_US] window per level, no codec;
     * - compressed audio (MP3, AAC, Ogg, Opus…) is decoded one
     *   [CODEC_WINDOW_US] window per bar of the seek bar
     *   ([CODEC_WINDOWS]), each window's level given to its share of the
     *   [count] levels.
     */
    private fun levelsOf(context: Context, uri: Uri, count: Int): DoubleArray {
        val extractor = MediaExtractor()
        var codec: MediaCodec? = null
        try {
            val format = openAudio(context, uri, extractor)
            val mime = format.getString(MediaFormat.KEY_MIME)!!
            val durationUs = if (format.containsKey(MediaFormat.KEY_DURATION)) {
                format.getLong(MediaFormat.KEY_DURATION)
            } else {
                0L
            }
            if (durationUs <= 0) throw IllegalArgumentException("unknown length")
            if (mime == MediaFormat.MIMETYPE_AUDIO_RAW) {
                return rawLevels(extractor, format, durationUs, count)
            }
            val windows = min(count, CODEC_WINDOWS)

            val decoder = startDecoder(format, mime)
            codec = decoder
            val pcm = Pcm.of(format, AudioFormat.ENCODING_PCM_16BIT)
            val info = MediaCodec.BufferInfo()
            val perWindow = DoubleArray(windows)
            val window = min(CODEC_WINDOW_US, durationUs / windows)
            for (i in 0 until windows) {
                if (Thread.currentThread().isInterrupted) throw InterruptedException()
                val shareStart = durationUs * i / windows
                val shareEnd = durationUs * (i + 1) / windows
                val from = shareStart + (shareEnd - shareStart - window) / 2
                val to = from + window
                extractor.seekTo(from, MediaExtractor.SEEK_TO_PREVIOUS_SYNC)
                if (i > 0) decoder.flush()
                var sum = 0.0
                var n = 0L
                decodeSpan(extractor, decoder, info, pcm, to, packUs = 0L) { buffer, startUs ->
                    val (s, k) = pcm.sumSquares(buffer, startUs, from, to)
                    sum += s
                    n += k
                }
                perWindow[i] = if (n == 0L) 0.0 else min(1.0, sqrt(sum / n))
            }
            return DoubleArray(count) { perWindow[it * windows / count] }
        } finally {
            try {
                codec?.stop()
            } catch (_: IllegalStateException) {
            }
            codec?.release()
            extractor.release()
        }
    }

    /**
     * Levels of PCM the extractor gives as it is (`audio/raw`): one
     * [RAW_WINDOW_US] window in the middle of each of the [count] shares,
     * read straight from the extractor.
     */
    private fun rawLevels(
        extractor: MediaExtractor,
        format: MediaFormat,
        durationUs: Long,
        count: Int,
    ): DoubleArray {
        val pcm = rawPcm(format)
        val buffer = rawBuffer(format)
        val window = min(RAW_WINDOW_US, durationUs / count)
        return DoubleArray(count) { i ->
            if (Thread.currentThread().isInterrupted) throw InterruptedException()
            val shareStart = durationUs * i / count
            val shareEnd = durationUs * (i + 1) / count
            val from = shareStart + (shareEnd - shareStart - window) / 2
            val to = from + window
            extractor.seekTo(from, MediaExtractor.SEEK_TO_PREVIOUS_SYNC)
            var sum = 0.0
            var n = 0L
            readRawSpan(extractor, buffer, to) { chunk, startUs ->
                val (s, k) = pcm.sumSquares(chunk, startUs, from, to)
                sum += s
                n += k
            }
            if (n == 0L) 0.0 else min(1.0, sqrt(sum / n))
        }
    }

    /**
     * WI-059: [uri]'s spectrum, decoded from start to end (the same reading
     * as the waveform's: `audio/raw` straight from the extractor, anything
     * else through MediaCodec), mixed to mono, and written to [file] (see
     * [Spectrum.encode]). Answers its frame count. Stops with
     * [InterruptedException] when its thread is interrupted.
     */
    private fun spectrumOf(context: Context, uri: Uri, file: File): Int {
        val extractor = MediaExtractor()
        var codec: MediaCodec? = null
        try {
            val format = openAudio(context, uri, extractor)
            val mime = format.getString(MediaFormat.KEY_MIME)!!
            extractor.seekTo(0, MediaExtractor.SEEK_TO_PREVIOUS_SYNC)
            val raw = mime == MediaFormat.MIMETYPE_AUDIO_RAW
            val pcm = if (raw) rawPcm(format) else Pcm.of(format, AudioFormat.ENCODING_PCM_16BIT)
            var builder: SpectrumBuilder? = null
            var mono = FloatArray(0)
            val sink = { buffer: ByteBuffer, _: Long ->
                val frames = pcm.frames(buffer)
                if (mono.size < frames) mono = FloatArray(frames)
                val n = pcm.mono(buffer, mono)
                (builder ?: SpectrumBuilder(pcm.sampleRate).also { builder = it }).add(mono, n)
            }
            if (raw) {
                readRawSpan(extractor, rawBuffer(format), WHOLE_TRACK_US, sink)
            } else {
                val decoder = startDecoder(format, mime)
                codec = decoder
                // MP3 frames carry their own sync word and length, and the
                // platform's MP3 decoder decodes every frame in a buffer:
                // packing frames saves a codec round trip per frame. Other
                // codecs (AAC, Opus, Vorbis) need one access unit a buffer.
                val packUs = if (mime == MediaFormat.MIMETYPE_AUDIO_MPEG) MP3_PACK_US else 0L
                decodeSpan(
                    extractor, decoder, MediaCodec.BufferInfo(), pcm, WHOLE_TRACK_US, packUs, sink,
                )
            }
            val spectrum = (builder ?: throw IllegalArgumentException("no audio decoded")).finish()
            if (Thread.currentThread().isInterrupted) throw InterruptedException()
            spectrum.writeTo(file)
            return spectrum.frameCount
        } finally {
            try {
                codec?.stop()
            } catch (_: IllegalStateException) {
            }
            codec?.release()
            extractor.release()
        }
    }

    /** Opens [uri] in [extractor] and selects its first audio track. */
    private fun openAudio(context: Context, uri: Uri, extractor: MediaExtractor): MediaFormat {
        extractor.setDataSource(context, uri, null)
        val track = (0 until extractor.trackCount).firstOrNull {
            extractor.getTrackFormat(it).getString(MediaFormat.KEY_MIME)
                ?.startsWith("audio/") == true
        } ?: throw IllegalArgumentException("no audio track")
        extractor.selectTrack(track)
        return extractor.getTrackFormat(track)
    }

    private fun startDecoder(format: MediaFormat, mime: String): MediaCodec {
        val decoder = MediaCodec.createDecoderByType(mime)
        try {
            decoder.configure(format, null, null, 0)
            decoder.start()
        } catch (e: Exception) {
            decoder.release()
            throw e
        }
        return decoder
    }

    private fun rawPcm(format: MediaFormat) = Pcm.of(
        format,
        format.getIntegerOr(MediaFormat.KEY_PCM_ENCODING, AudioFormat.ENCODING_PCM_16BIT),
    )

    private fun rawBuffer(format: MediaFormat): ByteBuffer = ByteBuffer.allocateDirect(
        max(RAW_BUFFER, format.getIntegerOr(MediaFormat.KEY_MAX_INPUT_SIZE, 0)),
    )

    /**
     * Decodes from where [extractor] stands until the samples pass [to] (µs)
     * or the track ends, giving each output buffer that starts before [to]
     * to [onPcm] (positioned on its PCM, native order) with its start time.
     * With [packUs] > 0 (self-delimiting frames only), each input buffer
     * takes the samples of up to [packUs] that fit in it.
     */
    private inline fun decodeSpan(
        extractor: MediaExtractor,
        decoder: MediaCodec,
        info: MediaCodec.BufferInfo,
        pcm: Pcm,
        to: Long,
        packUs: Long,
        onPcm: (ByteBuffer, Long) -> Unit,
    ) {
        var inputDone = false
        while (true) {
            if (Thread.currentThread().isInterrupted) throw InterruptedException()
            if (!inputDone) {
                val inIndex = decoder.dequeueInputBuffer(WAIT_US)
                if (inIndex >= 0) {
                    val input = decoder.getInputBuffer(inIndex)!!
                    val size = extractor.readSampleData(input, 0)
                    val at = extractor.sampleTime
                    if (size < 0 || at > to + SLACK_US) {
                        decoder.queueInputBuffer(
                            inIndex, 0, 0, 0, MediaCodec.BUFFER_FLAG_END_OF_STREAM,
                        )
                        inputDone = true
                    } else {
                        var filled = size
                        extractor.advance()
                        if (packUs > 0 && Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                            while (true) {
                                val next = extractor.sampleSize
                                val nextAt = extractor.sampleTime
                                if (next <= 0 || nextAt < 0 || nextAt - at >= packUs ||
                                    nextAt > to + SLACK_US || filled + next > input.capacity()
                                ) {
                                    break
                                }
                                filled += extractor.readSampleData(input, filled)
                                extractor.advance()
                            }
                        }
                        decoder.queueInputBuffer(inIndex, 0, filled, at, 0)
                    }
                }
            }
            val outIndex = decoder.dequeueOutputBuffer(info, WAIT_US)
            if (outIndex == MediaCodec.INFO_OUTPUT_FORMAT_CHANGED) {
                pcm.update(decoder.outputFormat)
            } else if (outIndex >= 0) {
                if (info.size > 0 && info.presentationTimeUs < to) {
                    val buffer = decoder.getOutputBuffer(outIndex)!!
                    buffer.position(info.offset)
                    buffer.limit(info.offset + info.size)
                    buffer.order(ByteOrder.nativeOrder())
                    onPcm(buffer, info.presentationTimeUs)
                }
                decoder.releaseOutputBuffer(outIndex, false)
                if (info.flags and MediaCodec.BUFFER_FLAG_END_OF_STREAM != 0) break
            }
        }
    }

    /**
     * Reads `audio/raw` samples from where [extractor] stands until one
     * starts at or after [to] (µs) or the track ends, giving each to [onPcm]
     * (in [buffer], native order) with its start time.
     */
    private inline fun readRawSpan(
        extractor: MediaExtractor,
        buffer: ByteBuffer,
        to: Long,
        onPcm: (ByteBuffer, Long) -> Unit,
    ) {
        while (true) {
            if (Thread.currentThread().isInterrupted) throw InterruptedException()
            buffer.clear()
            val size = extractor.readSampleData(buffer, 0)
            val at = extractor.sampleTime
            if (size < 0 || at >= to) break
            buffer.position(0)
            buffer.limit(size)
            buffer.order(ByteOrder.nativeOrder())
            onPcm(buffer, at)
            if (!extractor.advance()) break
        }
    }

    /** The PCM layout of a decoder's or extractor's output. */
    private class Pcm(var channels: Int, var sampleRate: Int, var encoding: Int) {
        private var shorts = ShortArray(0)
        private var floats = FloatArray(0)

        companion object {
            /** [format]'s channels and rate (mono, 44.1 kHz if missing). */
            fun of(format: MediaFormat, encoding: Int) = Pcm(
                channels = if (format.containsKey(MediaFormat.KEY_CHANNEL_COUNT)) {
                    max(1, format.getInteger(MediaFormat.KEY_CHANNEL_COUNT))
                } else {
                    1
                },
                sampleRate = if (format.containsKey(MediaFormat.KEY_SAMPLE_RATE)) {
                    max(1, format.getInteger(MediaFormat.KEY_SAMPLE_RATE))
                } else {
                    44100
                },
                encoding = encoding,
            )
        }

        fun update(format: MediaFormat) {
            if (format.containsKey(MediaFormat.KEY_CHANNEL_COUNT)) {
                channels = max(1, format.getInteger(MediaFormat.KEY_CHANNEL_COUNT))
            }
            if (format.containsKey(MediaFormat.KEY_SAMPLE_RATE)) {
                sampleRate = max(1, format.getInteger(MediaFormat.KEY_SAMPLE_RATE))
            }
            if (format.containsKey(MediaFormat.KEY_PCM_ENCODING)) {
                encoding = format.getInteger(MediaFormat.KEY_PCM_ENCODING)
            }
        }

        private val bytesPerSample: Int
            get() = when (encoding) {
                AudioFormat.ENCODING_PCM_FLOAT, AudioFormat.ENCODING_PCM_32BIT -> 4
                AudioFormat.ENCODING_PCM_24BIT_PACKED -> 3
                AudioFormat.ENCODING_PCM_8BIT -> 1
                else -> 2
            }

        /** WI-059: whole frames (one sample per channel) left in [buffer]. */
        fun frames(buffer: ByteBuffer): Int = buffer.remaining() / (bytesPerSample * channels)

        /**
         * WI-059: the frames left in [buffer] mixed to mono (-1–1) into
         * [out] (at least [frames] long); answers how many. Moves [buffer]'s
         * position past them.
         */
        fun mono(buffer: ByteBuffer, out: FloatArray): Int {
            val frames = frames(buffer)
            val values = frames * channels
            when (encoding) {
                AudioFormat.ENCODING_PCM_FLOAT -> {
                    if (floats.size < values) floats = FloatArray(values)
                    buffer.asFloatBuffer().get(floats, 0, values)
                    mix(out, frames) { floats[it] }
                }
                AudioFormat.ENCODING_PCM_32BIT -> {
                    val ints = buffer.asIntBuffer()
                    mix(out, frames) { (ints.get(it) / 2147483648.0).toFloat() }
                }
                AudioFormat.ENCODING_PCM_24BIT_PACKED -> {
                    val base = buffer.position()
                    val little = buffer.order() == ByteOrder.LITTLE_ENDIAN
                    mix(out, frames) { j ->
                        val o = base + j * 3
                        val b0 = buffer.get(o).toInt() and 0xFF
                        val b1 = buffer.get(o + 1).toInt() and 0xFF
                        val b2 = buffer.get(o + 2).toInt()
                        val raw = if (little) (b2 shl 16) or (b1 shl 8) or b0
                        else (b0.toByte().toInt() shl 16) or (b1 shl 8) or (b2 and 0xFF)
                        (raw / 8388608.0).toFloat()
                    }
                }
                AudioFormat.ENCODING_PCM_8BIT -> {
                    val base = buffer.position()
                    mix(out, frames) { ((buffer.get(base + it).toInt() and 0xFF) - 128) / 128f }
                }
                else -> {
                    if (shorts.size < values) shorts = ShortArray(values)
                    buffer.asShortBuffer().get(shorts, 0, values)
                    mix(out, frames) { shorts[it] / 32768f }
                }
            }
            buffer.position(buffer.position() + values * bytesPerSample)
            return frames
        }

        /** Mixes [frames] frames of `sample(index)` (interleaved) into [out]. */
        private inline fun mix(out: FloatArray, frames: Int, sample: (Int) -> Float) {
            val c = channels
            for (f in 0 until frames) {
                var sum = 0f
                for (ch in 0 until c) sum += sample(f * c + ch)
                out[f] = sum / c
            }
        }

        /**
         * The sum of squared samples (all channels) in [buffer] that fall in
         * [from]–[to] (µs), the buffer starting at [startUs], and how many.
         */
        fun sumSquares(buffer: ByteBuffer, startUs: Long, from: Long, to: Long): Pair<Double, Long> {
            val bytes = bytesPerSample
            val frames = buffer.remaining() / (bytes * channels)
            val usPerFrame = 1_000_000.0 / sampleRate
            val first = max(0, ((from - startUs) / usPerFrame).toInt())
            val last = min(frames, ((to - startUs) / usPerFrame).toInt())
            if (last <= first) return Pair(0.0, 0L)
            val values = (last - first) * channels
            var sum = 0.0
            buffer.position(buffer.position() + first * channels * bytes)
            when (encoding) {
                AudioFormat.ENCODING_PCM_FLOAT -> {
                    if (floats.size < values) floats = FloatArray(values)
                    buffer.asFloatBuffer().get(floats, 0, values)
                    for (j in 0 until values) sum += floats[j] * floats[j]
                }
                AudioFormat.ENCODING_PCM_32BIT -> {
                    val ints = buffer.asIntBuffer()
                    for (j in 0 until values) {
                        val v = ints.get(j) / 2147483648.0
                        sum += v * v
                    }
                }
                AudioFormat.ENCODING_PCM_24BIT_PACKED -> {
                    val base = buffer.position()
                    val little = buffer.order() == ByteOrder.LITTLE_ENDIAN
                    for (j in 0 until values) {
                        val o = base + j * 3
                        val b0 = buffer.get(o).toInt() and 0xFF
                        val b1 = buffer.get(o + 1).toInt() and 0xFF
                        val b2 = buffer.get(o + 2).toInt()
                        val raw = if (little) (b2 shl 16) or (b1 shl 8) or b0
                        else (b0.toByte().toInt() shl 16) or (b1 shl 8) or (b2 and 0xFF)
                        val v = raw / 8388608.0
                        sum += v * v
                    }
                }
                AudioFormat.ENCODING_PCM_8BIT -> {
                    for (j in 0 until values) {
                        val v = ((buffer.get().toInt() and 0xFF) - 128) / 128.0
                        sum += v * v
                    }
                }
                else -> {
                    if (shorts.size < values) shorts = ShortArray(values)
                    buffer.asShortBuffer().get(shorts, 0, values)
                    for (j in 0 until values) {
                        val v = shorts[j] / 32768.0
                        sum += v * v
                    }
                }
            }
            return Pair(sum, values.toLong())
        }
    }

    private fun MediaFormat.getIntegerOr(key: String, fallback: Int): Int =
        if (containsKey(key)) getInteger(key) else fallback

    companion object {
        const val CHANNEL = "offbeat/waveform"
        private const val MAX_COUNT = 4096

        /** Window read per level from raw PCM. */
        private const val RAW_WINDOW_US = 150_000L

        /** Window decoded per bar from compressed audio, and how many bars. */
        private const val CODEC_WINDOW_US = 100_000L
        private const val CODEC_WINDOWS = 70

        /** Smallest buffer for reading raw PCM from the extractor. */
        private const val RAW_BUFFER = 1 shl 20

        /** How far past a window the extractor reads before ending it. */
        private const val SLACK_US = 100_000L

        /** WI-059: MP3 audio packed into one decoder input buffer. */
        private const val MP3_PACK_US = 500_000L

        /** "To the end": past any track's length, far from overflowing. */
        private const val WHOLE_TRACK_US = Long.MAX_VALUE / 4

        /** Longest wait for a decoder buffer. */
        private const val WAIT_US = 2_000L
    }
}
