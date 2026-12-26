package studio.sonvella.sonvella

import android.app.Activity
import android.content.Context
import android.os.Handler
import android.os.Looper
import android.os.StatFs
import com.google.android.play.core.assetpacks.AssetPackManagerFactory
import com.google.android.play.core.assetpacks.AssetPackState
import com.google.android.play.core.assetpacks.AssetPackStateUpdateListener
import com.google.android.play.core.assetpacks.model.AssetPackStatus
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileNotFoundException
import java.io.InputStream
import java.util.concurrent.Executors

/** Lives as long as its engine. [window] is null while the app only plays. */
internal class StoreContentBridge(
    private val app: Context,
    messenger: BinaryMessenger,
    private val window: () -> Activity?,
) {
    private val main = Handler(Looper.getMainLooper())
    private val subscriptions = PlaySubscriptions(app, window)
    private val channel = MethodChannel(messenger, "studio.sonvella/store-content")
    private val manager = AssetPackManagerFactory.getInstance(app)
    private val io = Executors.newSingleThreadExecutor()
    private val states = mutableMapOf<String, AssetPackState>()
    private val listener = AssetPackStateUpdateListener { states[it.name()] = it }
    private val packName = Regex("[a-z][a-z0-9_]{0,49}")
    private val audioPath = Regex("sonvella/audio/[a-f0-9]{64}[.](wav|flac)")
    private val maxStreamed = 512L * 1024 * 1024
    private val maxCatalog = 32 * 1024 * 1024

    init {
        manager.registerListener(listener)
        channel.setMethodCallHandler(::handle)
    }

    fun close() {
        channel.setMethodCallHandler(null)
        manager.unregisterListener(listener)
        io.shutdown()
    }

    private fun handle(call: MethodCall, result: MethodChannel.Result) {
        try {
            when (call.method) {
                "catalog" -> readInBackground(result) {
                    try {
                        val bytes = app.assets.open("sonvella/catalog.json").use { it.bounded(maxCatalog) }
                        mapOf("platform" to "android", "bytes" to bytes)
                    } catch (_: FileNotFoundException) {
                        null
                    }
                }
                "status" -> {
                    val packs = packs(call.argument<List<String>>("packs"))
                    if (call.argument<Boolean>("online") == true) {
                        manager.getPackStates(packs)
                            .addOnSuccessListener { reply ->
                                // Query metadata without replacing the listener's active progress.
                                result.success(packs.associateWith { id -> describe(id, reply.packStates()[id]) })
                            }
                            .addOnFailureListener { failure(result, it) }
                    } else {
                        result.success(packs.associateWith { id -> describe(id, states[id]) })
                    }
                }
                "request" -> manager.fetch(packs(call.arguments<List<String>>()))
                    .addOnSuccessListener { reply ->
                        reply.packStates().forEach { (id, state) ->
                            if (states[id]?.status() !in setOf(AssetPackStatus.DOWNLOADING, AssetPackStatus.TRANSFERRING)) {
                                states[id] = state
                            }
                        }
                        result.success(null)
                    }
                    .addOnFailureListener { failure(result, it) }
                "cancel" -> {
                    states.putAll(manager.cancel(packs(call.arguments<List<String>>())).packStates())
                    result.success(null)
                }
                "confirm" -> manager.showConfirmationDialog(requireNotNull(window()))
                    .addOnSuccessListener { result.success(null) }
                    .addOnFailureListener { failure(result, it) }
                "remove" -> {
                    val pack = id(call.arguments<String>())
                    manager.removePack(pack)
                        .addOnSuccessListener {
                            states.remove(pack)
                            result.success(null)
                        }
                        .addOnFailureListener { failure(result, it) }
                }
                "read" -> {
                    val pack = id(call.argument<String>("pack"))
                    val path = requireNotNull(call.argument<String>("path"))
                    val max = requireNotNull(call.argument<Int>("maxBytes"))
                    require(audioPath.matches(path) && max in 44..32 * 1024 * 1024)
                    val folder = manager.getPackLocation(pack)?.assetsPath()
                    readInBackground(result) {
                        val file = folder?.let { File(it, path) }
                        if (file?.isFile == true && file.length() == max.toLong()) {
                            file.inputStream().use { it.bounded(max) }.takeIf { it.size == max }
                        } else null
                    }
                }
                "path" -> {
                    // Play keeps on-demand packs as files: hand back the path so
                    // long FLAC streams from the pack instead of a copy in memory.
                    val pack = id(call.argument<String>("pack"))
                    val path = requireNotNull(call.argument<String>("path"))
                    val size = requireNotNull(call.argument<Number>("bytes")).toLong()
                    require(audioPath.matches(path) && size in 44..maxStreamed)
                    val folder = manager.getPackLocation(pack)?.assetsPath()
                    val file = folder?.let { File(it, path) }
                    result.success(file?.takeIf { it.isFile && it.length() == size }?.absolutePath)
                }
                "entitled" -> subscriptions.entitled(requireNotNull(call.arguments<String>()), result)
                "offer", "purchase" -> {
                    // Offer lists every base plan; purchase buys the named one
                    // (monthly or yearly) with that plan's offer token.
                    val product = requireNotNull(call.argument<String>("product"))
                    val basePlan = requireNotNull(call.argument<String>("basePlan"))
                    require(product.length in 1..100 && basePlan.length in 1..63)
                    if (call.method == "offer") subscriptions.offer(product, result)
                    else subscriptions.purchase(product, basePlan, result)
                }
                "disk" -> result.success(StatFs(app.filesDir.absolutePath).availableBytes)
                else -> result.notImplemented()
            }
        } catch (error: Exception) {
            failure(result, error)
        }
    }

    private fun describe(id: String, state: AssetPackState?): Map<String, Any> {
        val status = if (manager.getPackLocation(id) != null) "ready" else when (state?.status()) {
            AssetPackStatus.PENDING -> "queued"
            AssetPackStatus.WAITING_FOR_WIFI -> "waitingForNetwork"
            AssetPackStatus.REQUIRES_USER_CONFIRMATION -> "needsConfirmation"
            AssetPackStatus.DOWNLOADING -> "downloading"
            AssetPackStatus.TRANSFERRING -> "installing"
            AssetPackStatus.FAILED -> "failed"
            AssetPackStatus.CANCELED -> "cancelled"
            AssetPackStatus.NOT_INSTALLED, AssetPackStatus.COMPLETED, null -> "missing"
            else -> "unavailable"
        }
        return mapOf(
            "state" to status,
            "received" to (state?.bytesDownloaded() ?: 0L),
            "total" to (state?.totalBytesToDownload() ?: 0L),
            "error" to (state?.errorCode() ?: 0),
            "cancellable" to (status in setOf("queued", "waitingForNetwork", "needsConfirmation", "downloading")),
        )
    }

    private fun id(value: String?): String = requireNotNull(value).also { require(packName.matches(it)) }

    private fun packs(values: List<String>?): List<String> {
        val list = requireNotNull(values)
        require(list.size in 1..100)
        return list.map(::id).distinct()
    }

    private fun readInBackground(result: MethodChannel.Result, action: () -> Any?) {
        io.execute {
            try {
                val value = action()
                main.post { result.success(value) }
            } catch (error: Exception) {
                main.post { failure(result, error) }
            }
        }
    }

    private fun InputStream.bounded(limit: Int): ByteArray {
        val output = java.io.ByteArrayOutputStream()
        val chunk = ByteArray(8192)
        while (true) {
            val count = read(chunk)
            if (count == -1) break
            require(output.size() <= limit - count)
            output.write(chunk, 0, count)
        }
        return output.toByteArray()
    }

    private fun failure(result: MethodChannel.Result, error: Exception) {
        result.error("store_content", error.javaClass.simpleName, error.message?.take(300))
    }

}
