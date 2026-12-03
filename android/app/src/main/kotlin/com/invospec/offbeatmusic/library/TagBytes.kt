package com.invospec.offbeatmusic.library

// WI-057: byte access and numbers shared by the tag readers read from a
// file's bytes: [ReplayGainTags] (WI-042), [Id3v2] and [WavTags]. Moved out of
// `ReplayGainTags` unchanged.

import java.nio.ByteBuffer
import java.nio.channels.FileChannel

/** Reads [n] bytes at [pos]; null when the source ends before. */
internal fun interface ByteSource {
    fun read(pos: Long, n: Int): ByteArray?
}

internal fun arraySource(bytes: ByteArray) = ByteSource { pos, n ->
    if (pos < 0 || n < 0 || pos + n > bytes.size) {
        null
    } else {
        bytes.copyOfRange(pos.toInt(), pos.toInt() + n)
    }
}

internal fun readAt(channel: FileChannel, pos: Long, n: Int): ByteArray? {
    if (pos < 0 || n < 0) return null
    val buffer = ByteBuffer.allocate(n)
    var at = pos
    while (buffer.hasRemaining()) {
        val read = channel.read(buffer, at)
        if (read <= 0) return null
        at += read
    }
    return buffer.array()
}

internal fun ascii(b: ByteArray, from: Int, n: Int): String =
    if (from + n > b.size) "" else String(b, from, n, Charsets.ISO_8859_1)

private fun u(b: ByteArray, i: Int) = b[i].toInt() and 0xFF

internal fun syncsafe(b: ByteArray, i: Int): Int =
    (u(b, i) and 0x7F shl 21) or (u(b, i + 1) and 0x7F shl 14) or
        (u(b, i + 2) and 0x7F shl 7) or (u(b, i + 3) and 0x7F)

internal fun int24(b: ByteArray, i: Int): Int =
    (u(b, i) shl 16) or (u(b, i + 1) shl 8) or u(b, i + 2)

/** Unsigned 32-bit big-endian. */
internal fun int32(b: ByteArray, i: Int): Long =
    ((u(b, i).toLong() shl 24) or (u(b, i + 1).toLong() shl 16) or
        (u(b, i + 2).toLong() shl 8) or u(b, i + 3).toLong())

internal fun int64(b: ByteArray): Long = (int32(b, 0) shl 32) or int32(b, 4)

/** Unsigned 32-bit little-endian at [i]. */
internal fun uint32le(b: ByteArray, i: Int = 0): Long =
    (u(b, i).toLong() or (u(b, i + 1).toLong() shl 8) or
        (u(b, i + 2).toLong() shl 16) or (u(b, i + 3).toLong() shl 24))

/** 64-bit little-endian at [i]. */
internal fun int64le(b: ByteArray, i: Int): Long =
    uint32le(b, i) or (uint32le(b, i + 4) shl 32)

/**
 * [src] (of [size] bytes) read through one [block]-byte read-ahead buffer:
 * small reads near each other cost one read of the source (WI-057: a WAV
 * file's header, `fmt`, `LIST`/`INFO` and `data` header usually take one
 * read instead of about 24, each a trip through Android's storage layer).
 * Reads larger than [block] go straight to [src].
 */
internal fun blockSource(src: ByteSource, size: Long, block: Int = 8192): ByteSource {
    var start = -1L
    var bytes = ByteArray(0)
    return ByteSource { pos, n ->
        when {
            pos < 0 || n < 0 || pos + n > size -> null
            n > block -> src.read(pos, n)
            else -> {
                if (start < 0 || pos < start || pos + n > start + bytes.size) {
                    val length = minOf(block.toLong(), size - pos).toInt()
                    bytes = src.read(pos, length) ?: return@ByteSource null
                    start = pos
                }
                val from = (pos - start).toInt()
                bytes.copyOfRange(from, from + n)
            }
        }
    }
}
