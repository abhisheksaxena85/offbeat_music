package com.invospec.offbeatmusic.player

// WI-036 (owner instruction 2026-12-02: recommended option taken): Studio's
// waveform seek on Now Playing. Decodes a track with the platform's own
// decoders (MediaExtractor + MediaCodec) on one worker thread, never on the
// main thread, and answers its loudness over time. Read only. The protocol
// is documented on `ChannelWaveformSource` (Dart).

import android.content.Context
import android.media.AudioFormat
import android.media.MediaCodec
import android.media.MediaExtractor
import android.media.MediaFormat
import android.net.Uri
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.nio.ByteBuffer
import java.nio.ByteOrder
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors
import java.util.concurrent.RejectedExecutionException
import kotlin.math.max
import kotlin.math.min
import kotlin.math.sqrt

/** Channel `offbeat/waveform`; added to the engine by `MainActivity`. */
class WaveformPlugin : FlutterPlugin, MethodChannel.MethodCallHandler {

    private var channel: MethodChannel? = null
    private var context: Context? = null

    // One worker: waveforms are made one after another, off the main thread.
    private var worker: ExecutorService? = null
    private val mainThread = Handler(Looper.getMainLooper())

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        context = binding.applicationContext
        worker = Executors.newSingleThreadExecutor()
        channel = MethodChannel(binding.binaryMessenger, CHANNEL).also {
            it.setMethodCallHandler(this)
        }
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel?.setMethodCallHandler(null)
        channel = null
        worker?.shutdownNow()
        worker = null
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
            extractor.setDataSource(context, uri, null)
            val track = (0 until extractor.trackCount).firstOrNull {
                extractor.getTrackFormat(it).getString(MediaFormat.KEY_MIME)
                    ?.startsWith("audio/") == true
            } ?: throw IllegalArgumentException("no audio track")
            extractor.selectTrack(track)
            val format = extractor.getTrackFormat(track)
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

            val decoder = MediaCodec.createDecoderByType(mime)
            codec = decoder
            decoder.configure(format, null, null, 0)
            decoder.start()
            val pcm = Pcm(
                channels = max(1, format.getIntegerOr(MediaFormat.KEY_CHANNEL_COUNT, 1)),
                sampleRate = max(1, format.getIntegerOr(MediaFormat.KEY_SAMPLE_RATE, 44100)),
                encoding = AudioFormat.ENCODING_PCM_16BIT,
            )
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
                var inputDone = false
                while (true) {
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
                                decoder.queueInputBuffer(inIndex, 0, size, at, 0)
                                extractor.advance()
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
                            val (s, k) = pcm.sumSquares(buffer, info.presentationTimeUs, from, to)
                            sum += s
                            n += k
                        }
                        decoder.releaseOutputBuffer(outIndex, false)
                        if (info.flags and MediaCodec.BUFFER_FLAG_END_OF_STREAM != 0) break
                    }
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
        val pcm = Pcm(
            channels = max(1, format.getIntegerOr(MediaFormat.KEY_CHANNEL_COUNT, 1)),
            sampleRate = max(1, format.getIntegerOr(MediaFormat.KEY_SAMPLE_RATE, 44100)),
            encoding = format.getIntegerOr(
                MediaFormat.KEY_PCM_ENCODING, AudioFormat.ENCODING_PCM_16BIT,
            ),
        )
        val buffer = ByteBuffer.allocateDirect(
            max(RAW_BUFFER, format.getIntegerOr(MediaFormat.KEY_MAX_INPUT_SIZE, 0)),
        )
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
            while (true) {
                buffer.clear()
                val size = extractor.readSampleData(buffer, 0)
                val at = extractor.sampleTime
                if (size < 0 || at >= to) break
                buffer.position(0)
                buffer.limit(size)
                buffer.order(ByteOrder.nativeOrder())
                val (s, k) = pcm.sumSquares(buffer, at, from, to)
                sum += s
                n += k
                if (!extractor.advance()) break
            }
            if (n == 0L) 0.0 else min(1.0, sqrt(sum / n))
        }
    }

    /** The PCM layout of a decoder's or extractor's output. */
    private class Pcm(var channels: Int, var sampleRate: Int, var encoding: Int) {
        private var shorts = ShortArray(0)
        private var floats = FloatArray(0)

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

        /**
         * The sum of squared samples (all channels) in [buffer] that fall in
         * [from]–[to] (µs), the buffer starting at [startUs], and how many.
         */
        fun sumSquares(buffer: ByteBuffer, startUs: Long, from: Long, to: Long): Pair<Double, Long> {
            val bytes = when (encoding) {
                AudioFormat.ENCODING_PCM_FLOAT, AudioFormat.ENCODING_PCM_32BIT -> 4
                AudioFormat.ENCODING_PCM_24BIT_PACKED -> 3
                AudioFormat.ENCODING_PCM_8BIT -> 1
                else -> 2
            }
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

        /** Longest wait for a decoder buffer. */
        private const val WAIT_US = 2_000L
    }
}
