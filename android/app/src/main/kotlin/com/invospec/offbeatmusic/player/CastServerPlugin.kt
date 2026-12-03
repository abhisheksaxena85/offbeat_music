package com.invospec.offbeatmusic.player

// WI-062 (ADR-013): runs `CastFileServer` for the Cast receiver while a cast
// session is active. The protocol is documented on `ChannelCastMediaServer`
// (Dart).

import android.app.Activity
import android.content.Context
import android.content.pm.PackageManager
import android.media.MediaExtractor
import android.net.ConnectivityManager
import android.net.NetworkCapabilities
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.ParcelFileDescriptor
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.plugin.common.PluginRegistry
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileInputStream
import java.io.InputStream
import java.net.Inet4Address
import java.net.InetAddress
import java.util.concurrent.ConcurrentHashMap
import java.util.concurrent.Executors

/**
 * Channel `offbeat/cast_server`; added to the engine by `MainActivity`.
 * Sends only what Dart registered (the cast queue's songs and pictures), on
 * the Wi-Fi address, while Dart keeps it started.
 *
 * Android 17 (API 37, this app's target) blocks an app's local-network
 * traffic, incoming connections included, without ACCESS_LOCAL_NETWORK (a
 * runtime permission in the Nearby devices group). `start` asks for it right
 * before the server opens, the first local access the app makes (the Cast
 * SDK's own discovery runs in Google Play services and needs none).
 */
class CastServerPlugin :
    FlutterPlugin,
    ActivityAware,
    PluginRegistry.RequestPermissionsResultListener,
    MethodChannel.MethodCallHandler {

    private var channel: MethodChannel? = null
    private var context: Context? = null
    private val types = ConcurrentHashMap<String, String>()
    private val server = CastFileServer(CastMediaOpener { open(it) })
    private val worker = Executors.newSingleThreadExecutor()
    private val main = Handler(Looper.getMainLooper())
    private var activity: ActivityPluginBinding? = null

    /** `start` calls waiting for the permission answer. */
    private val waiting = ArrayList<MethodChannel.Result>()

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        context = binding.applicationContext
        channel = MethodChannel(binding.binaryMessenger, CHANNEL).also {
            it.setMethodCallHandler(this)
        }
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel?.setMethodCallHandler(null)
        channel = null
        worker.execute { server.stop() }
    }

    override fun onAttachedToActivity(binding: ActivityPluginBinding) {
        activity = binding
        binding.addRequestPermissionsResultListener(this)
    }

    override fun onDetachedFromActivityForConfigChanges() = onDetachedFromActivity()

    override fun onReattachedToActivityForConfigChanges(binding: ActivityPluginBinding) =
        onAttachedToActivity(binding)

    override fun onDetachedFromActivity() {
        activity?.removeRequestPermissionsResultListener(this)
        activity = null
    }

    private fun hasLocalNetwork(): Boolean {
        if (Build.VERSION.SDK_INT < LOCAL_NETWORK_API) return true
        val ctx = context ?: return false
        return ctx.checkSelfPermission(LOCAL_NETWORK) == PackageManager.PERMISSION_GRANTED
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ): Boolean {
        if (requestCode != REQUEST_CODE) return false
        val granted = hasLocalNetwork()
        val results = ArrayList(waiting)
        waiting.clear()
        for (result in results) {
            if (granted) {
                startServer(result)
            } else {
                result.error("localNetworkDenied", "Local network access refused", null)
            }
        }
        return true
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "start" -> {
                if (hasLocalNetwork()) {
                    startServer(result)
                    return
                }
                val current: Activity? = activity?.activity
                if (current == null) {
                    result.error("localNetworkDenied", "No screen to ask for local network access", null)
                    return
                }
                waiting.add(result)
                if (waiting.size == 1) {
                    current.requestPermissions(arrayOf(LOCAL_NETWORK), REQUEST_CODE)
                }
            }
            "serve" -> {
                val entries = call.argument<List<Map<String, Any?>>>("entries")
                if (entries == null) {
                    result.error("badArgs", "entries missing", null)
                    return
                }
                worker.execute { serve(entries, result) }
            }
            "stop" -> worker.execute {
                server.stop()
                types.clear()
                main.post { result.success(null) }
            }
            else -> result.notImplemented()
        }
    }

    private fun startServer(result: MethodChannel.Result) = worker.execute {
        val address = wifiAddress()
        if (address == null) {
            main.post { result.error("noWifi", "No Wi-Fi address", null) }
            return@execute
        }
        try {
            val port = server.start(address)
            types.clear()
            main.post {
                result.success(mapOf("host" to address.hostAddress, "port" to port))
            }
        } catch (e: Exception) {
            main.post { result.error("failed", e.message, null) }
        }
    }

    private fun serve(entries: List<Map<String, Any?>>, result: MethodChannel.Result) {
        if (!server.isRunning) {
            main.post { result.error("notRunning", "Start the server first", null) }
            return
        }
        val answers = ArrayList<Map<String, Any?>>()
        val served = LinkedHashMap<String, String>()
        for (entry in entries) {
            val key = entry["key"] as? String ?: continue
            val source = entry["source"] as? String ?: continue
            val format = when (entry["kind"]) {
                "image" -> imageType(source)?.let { CastFormat(it, true) }
                else -> audioFormat(source)
            } ?: CastFormat("application/octet-stream", false)
            if (format.castable) {
                types[source] = format.contentType
                served[key] = source
            }
            answers.add(
                mapOf("key" to key, "contentType" to format.contentType, "castable" to format.castable),
            )
        }
        val urls = try {
            server.serve(served)
        } catch (e: Exception) {
            main.post { result.error("failed", e.message, null) }
            return
        }
        val withUrls = answers.map { answer -> answer + ("url" to urls[answer["key"]]) }
        main.post { result.success(withUrls) }
    }

    /** The phone's IPv4 address on Wi-Fi (or Ethernet), or null. */
    private fun wifiAddress(): InetAddress? {
        val manager = context?.getSystemService(Context.CONNECTIVITY_SERVICE) as? ConnectivityManager
            ?: return null
        val networks = listOfNotNull(manager.activeNetwork) + manager.allNetworks.toList()
        for (network in networks.distinct()) {
            val caps = manager.getNetworkCapabilities(network) ?: continue
            if (!caps.hasTransport(NetworkCapabilities.TRANSPORT_WIFI) &&
                !caps.hasTransport(NetworkCapabilities.TRANSPORT_ETHERNET)
            ) {
                continue
            }
            val address = manager.getLinkProperties(network)?.linkAddresses
                ?.map { it.address }
                ?.firstOrNull { it is Inet4Address && !it.isLoopbackAddress && !it.isLinkLocalAddress }
            if (address != null) return address
        }
        return null
    }

    private fun audioFormat(source: String): CastFormat? {
        val ctx = context ?: return null
        val uri = Uri.parse(source)
        val mime = if (uri.scheme == "content") ctx.contentResolver.getType(uri) else null
        val codec = if (CastFormats.needsCodec(mime)) codecOf(ctx, uri) else null
        return CastFormats.of(mime, codec)
    }

    /** The first audio track's MIME type, read with MediaExtractor. */
    private fun codecOf(ctx: Context, uri: Uri): String? {
        val extractor = MediaExtractor()
        return try {
            extractor.setDataSource(ctx, uri, null)
            (0 until extractor.trackCount)
                .mapNotNull { extractor.getTrackFormat(it).getString(android.media.MediaFormat.KEY_MIME) }
                .firstOrNull { it.startsWith("audio/") }
        } catch (_: Exception) {
            null
        } finally {
            extractor.release()
        }
    }

    private fun imageType(source: String): String? = try {
        openStream(source, 0)?.use { input ->
            val head = ByteArray(12)
            var read = 0
            while (read < head.size) {
                val n = input.read(head, read, head.size - read)
                if (n < 0) break
                read += n
            }
            CastFormats.imageType(head.copyOf(read))
        }
    } catch (_: Exception) {
        null
    }

    private fun open(source: String): CastMedia? {
        val type = types[source] ?: return null
        val length = lengthOf(source) ?: return null
        return object : CastMedia {
            override val length = length
            override val contentType = type
            override fun open(offset: Long): InputStream =
                openStream(source, offset) ?: throw java.io.FileNotFoundException(source)
        }
    }

    private fun lengthOf(source: String): Long? {
        val uri = Uri.parse(source)
        if (uri.scheme == "content") {
            val ctx = context ?: return null
            return ctx.contentResolver.openFileDescriptor(uri, "r")?.use { it.statSize }
                ?.takeIf { it >= 0 }
        }
        val file = fileOf(source) ?: return null
        return if (file.isFile) file.length() else null
    }

    private fun openStream(source: String, offset: Long): InputStream? {
        val uri = Uri.parse(source)
        if (uri.scheme == "content") {
            val ctx = context ?: return null
            val descriptor = ctx.contentResolver.openFileDescriptor(uri, "r") ?: return null
            val stream = ParcelFileDescriptor.AutoCloseInputStream(descriptor)
            stream.channel.position(offset)
            return stream
        }
        val file = fileOf(source) ?: return null
        val stream = FileInputStream(file)
        stream.channel.position(offset)
        return stream
    }

    private fun fileOf(source: String): File? {
        val uri = Uri.parse(source)
        return when (uri.scheme) {
            "file" -> uri.path?.let { File(it) }
            null -> File(source)
            else -> null
        }
    }

    private companion object {
        const val CHANNEL = "offbeat/cast_server"
        const val LOCAL_NETWORK = "android.permission.ACCESS_LOCAL_NETWORK"
        const val LOCAL_NETWORK_API = 37
        const val REQUEST_CODE = 0x0CA5
    }
}
