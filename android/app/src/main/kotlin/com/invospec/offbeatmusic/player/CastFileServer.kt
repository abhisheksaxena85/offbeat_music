package com.invospec.offbeatmusic.player

// WI-062 (ADR-013): the small HTTP server a Cast receiver fetches the queued
// songs and their artwork from. Plain Kotlin (no Android types), so it is
// tested on the JVM (src/test/.../player/CastFileServerTest.kt); the Android
// side (content:// files, the Wi-Fi address) is `CastServerPlugin`.

import java.io.BufferedInputStream
import java.io.IOException
import java.io.InputStream
import java.io.OutputStream
import java.net.InetAddress
import java.net.InetSocketAddress
import java.net.ServerSocket
import java.net.Socket
import java.net.SocketException
import java.security.MessageDigest
import java.security.SecureRandom
import java.util.concurrent.ConcurrentHashMap
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors

/** One file the server can send: its size, type and bytes from an offset. */
interface CastMedia {
    /** Size in bytes. */
    val length: Long

    /** MIME type sent as Content-Type. */
    val contentType: String

    /** The bytes from [offset] on; the caller closes the stream. */
    fun open(offset: Long): InputStream
}

/** Finds the file a registered source names; null when it cannot be read. */
fun interface CastMediaOpener {
    fun open(source: String): CastMedia?
}

/**
 * Serves registered sources at `http://<address>:<port>/<token>/<key>`, with
 * single byte ranges (`Range: bytes=a-b`, `a-`, `-n`) and HEAD.
 *
 * - Only keys registered with [serve] are served; a key names a source, the
 *   URL never carries a path or a content URI.
 * - The token is new at each [start] (128 random bits); a wrong token is
 *   refused with 403, compared in constant time.
 * - Bound to one address (the phone's Wi-Fi address), never to all.
 * - One request per connection (`Connection: close`), at most [threads]
 *   at once; [stop] closes the socket and every open connection.
 */
class CastFileServer(
    private val opener: CastMediaOpener,
    private val threads: Int = 4,
    private val random: SecureRandom = SecureRandom(),
) {
    private var socket: ServerSocket? = null
    private var pool: ExecutorService? = null
    private val clients: MutableSet<Socket> = ConcurrentHashMap.newKeySet()
    private val sources = ConcurrentHashMap<String, String>()

    /** The current token; empty while stopped. */
    @Volatile
    var token: String = ""
        private set

    @Volatile
    private var base: String = ""

    val isRunning: Boolean
        @Synchronized get() = socket?.isClosed == false

    /** The port, or -1 while stopped. */
    val port: Int
        @Synchronized get() = socket?.takeIf { !it.isClosed }?.localPort ?: -1

    /**
     * Starts on [address] (any free port) with a new token and no sources;
     * running already on [address]: keeps going as it is. Answers the port.
     */
    @Synchronized
    fun start(address: InetAddress): Int {
        socket?.let { if (!it.isClosed && it.inetAddress == address) return it.localPort }
        stop()
        val server = ServerSocket()
        server.reuseAddress = true
        server.bind(InetSocketAddress(address, 0))
        token = newToken()
        val host = if (address.address.size == 16) "[${address.hostAddress}]" else address.hostAddress
        base = "http://$host:${server.localPort}/$token/"
        val workers = Executors.newFixedThreadPool(threads)
        socket = server
        pool = workers
        Thread({ accept(server, workers) }, "cast-file-server").apply {
            isDaemon = true
            start()
        }
        return server.localPort
    }

    /** Stops: no more requests, open ones are cut, the sources forgotten. */
    @Synchronized
    fun stop() {
        socket?.closeQuietly()
        socket = null
        pool?.shutdownNow()
        pool = null
        for (client in clients) client.closeQuietly()
        clients.clear()
        sources.clear()
        token = ""
        base = ""
    }

    /**
     * Makes [entries] (key → source) the served set, replacing the earlier
     * one; answers each key's URL. Keys are letters, digits, `-` and `_`.
     */
    fun serve(entries: Map<String, String>): Map<String, String> {
        check(isRunning) { "not running" }
        for (key in entries.keys) require(KEY.matches(key)) { "bad key: $key" }
        sources.keys.retainAll(entries.keys)
        sources.putAll(entries)
        return entries.keys.associateWith { base + it }
    }

    private fun accept(server: ServerSocket, workers: ExecutorService) {
        while (!server.isClosed) {
            val client = try {
                server.accept()
            } catch (_: IOException) {
                break
            }
            clients.add(client)
            try {
                workers.execute {
                    try {
                        handle(client)
                    } finally {
                        clients.remove(client)
                        client.closeQuietly()
                    }
                }
            } catch (_: Exception) {
                clients.remove(client)
                client.closeQuietly()
            }
        }
    }

    private fun handle(client: Socket) {
        client.soTimeout = TIMEOUT_MS
        val input = BufferedInputStream(client.getInputStream())
        val output = client.getOutputStream()
        try {
            val request = readRequest(input) ?: return respond(output, 400, "Bad Request")
            if (request.method != "GET" && request.method != "HEAD") {
                return respond(output, 405, "Method Not Allowed", "Allow: GET, HEAD\r\n")
            }
            val parts = request.path.substringBefore('?').removePrefix("/").split('/')
            if (parts.size != 2) return respond(output, 404, "Not Found")
            val expected = token
            if (expected.isEmpty() ||
                !MessageDigest.isEqual(parts[0].toByteArray(), expected.toByteArray())
            ) {
                return respond(output, 403, "Forbidden")
            }
            val source = sources[parts[1]] ?: return respond(output, 404, "Not Found")
            val media = try {
                opener.open(source)
            } catch (_: Exception) {
                null
            } ?: return respond(output, 404, "Not Found")
            send(output, request, media)
        } catch (_: SocketException) {
            // The receiver closed the connection (it often does after a few
            // bytes, then asks for a range) or the server stopped.
        } catch (_: IOException) {
        }
    }

    private fun send(output: OutputStream, request: Request, media: CastMedia) {
        val length = media.length
        val range = request.headers["range"]?.let { parseRange(it, length) }
        if (range == ByteRange.UNSATISFIABLE) {
            return respond(output, 416, "Range Not Satisfiable", "Content-Range: bytes */$length\r\n")
        }
        val start = range?.start ?: 0L
        val end = range?.end ?: (length - 1)
        val count = if (length == 0L) 0L else end - start + 1
        val head = StringBuilder()
        if (range != null) {
            head.append("HTTP/1.1 206 Partial Content\r\n")
            head.append("Content-Range: bytes $start-$end/$length\r\n")
        } else {
            head.append("HTTP/1.1 200 OK\r\n")
        }
        head.append("Content-Type: ${media.contentType}\r\n")
        head.append("Content-Length: $count\r\n")
        head.append(COMMON_HEADERS)
        head.append("\r\n")
        output.write(head.toString().toByteArray(Charsets.ISO_8859_1))
        if (request.method == "GET" && count > 0) {
            media.open(start).use { copy(it, output, count) }
        }
        output.flush()
    }

    private fun copy(input: InputStream, output: OutputStream, count: Long) {
        val buffer = ByteArray(64 * 1024)
        var left = count
        while (left > 0) {
            val read = input.read(buffer, 0, minOf(buffer.size.toLong(), left).toInt())
            if (read < 0) break
            output.write(buffer, 0, read)
            left -= read
        }
    }

    private fun respond(output: OutputStream, code: Int, reason: String, extra: String = "") {
        val head = "HTTP/1.1 $code $reason\r\n${extra}Content-Length: 0\r\n$COMMON_HEADERS\r\n"
        output.write(head.toByteArray(Charsets.ISO_8859_1))
        output.flush()
    }

    private fun newToken(): String {
        val bytes = ByteArray(16)
        random.nextBytes(bytes)
        return bytes.joinToString("") { "%02x".format(it) }
    }

    private class Request(val method: String, val path: String, val headers: Map<String, String>)

    /** The request line and headers; null when malformed or too long. */
    private fun readRequest(input: InputStream): Request? {
        val line = readLine(input) ?: return null
        val parts = line.split(' ')
        if (parts.size != 3 || !parts[2].startsWith("HTTP/")) return null
        val headers = HashMap<String, String>()
        repeat(MAX_HEADERS) {
            val header = readLine(input) ?: return null
            if (header.isEmpty()) return Request(parts[0], parts[1], headers)
            val colon = header.indexOf(':')
            if (colon > 0) {
                headers[header.substring(0, colon).trim().lowercase()] = header.substring(colon + 1).trim()
            }
        }
        return null
    }

    private fun readLine(input: InputStream): String? {
        val bytes = StringBuilder()
        while (bytes.length < MAX_LINE) {
            val b = input.read()
            if (b < 0) return null
            if (b == '\n'.code) return bytes.toString().removeSuffix("\r")
            bytes.append(b.toChar())
        }
        return null
    }

    companion object {
        private val KEY = Regex("[A-Za-z0-9_-]{1,64}")
        private const val TIMEOUT_MS = 30_000
        private const val MAX_LINE = 8 * 1024
        private const val MAX_HEADERS = 64
        private const val COMMON_HEADERS =
            "Accept-Ranges: bytes\r\n" +
                "Access-Control-Allow-Origin: *\r\n" +
                "Cache-Control: no-store\r\n" +
                "Connection: close\r\n"

        /**
         * The single byte range [header] asks for in a file of [length]
         * bytes; null to send the whole file (no or unusable header, or
         * several ranges); [ByteRange.UNSATISFIABLE] when it starts past the
         * end.
         */
        fun parseRange(header: String, length: Long): ByteRange? {
            val spec = header.trim()
            if (!spec.startsWith("bytes=", ignoreCase = true)) return null
            val value = spec.substring(6).trim()
            if (value.contains(',')) return null
            val dash = value.indexOf('-')
            if (dash < 0) return null
            val first = value.substring(0, dash).trim()
            val last = value.substring(dash + 1).trim()
            if (first.isEmpty()) {
                val suffix = last.toLongOrNull() ?: return null
                if (suffix <= 0 || length == 0L) return ByteRange.UNSATISFIABLE
                return ByteRange(maxOf(0L, length - suffix), length - 1)
            }
            val start = first.toLongOrNull() ?: return null
            if (start < 0) return null
            val end = if (last.isEmpty()) Long.MAX_VALUE else (last.toLongOrNull() ?: return null)
            if (start >= length && end >= start) return ByteRange.UNSATISFIABLE
            if (end < start) return null
            return ByteRange(start, minOf(end, length - 1))
        }
    }
}

/** An inclusive byte range. */
data class ByteRange(val start: Long, val end: Long) {
    companion object {
        val UNSATISFIABLE = ByteRange(-1, -1)
    }
}

private fun java.io.Closeable.closeQuietly() {
    try {
        close()
    } catch (_: IOException) {
    }
}
