package studio.sonvella.sonvella

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.BroadcastReceiver
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.BitmapShader
import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.RectF
import android.graphics.Shader
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.SystemClock
import android.util.SizeF
import android.view.View
import android.widget.RemoteViews
import com.ryanheise.audioservice.AudioServicePlugin
import io.flutter.embedding.engine.FlutterEngineCache
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.StandardMethodCodec
import org.json.JSONArray
import org.json.JSONObject
import java.io.File
import java.security.MessageDigest

/**
 * The player widgets' side of `lib/player_widgets.dart`. The app sends the
 * whole state as JSON (strings, cover file, timer end); this draws it and
 * queues taps for the app. No playback logic lives here.
 */
object PlayerWidgets {
    const val CHANNEL = "studio.sonvella/player-widgets"
    private const val PREFS = "sonvella_player_widgets"
    private const val STATE = "state"
    private const val PENDING = "pending"
    private const val MAX_PENDING = 8

    private var channel: MethodChannel? = null

    private val actionPattern =
        Regex("^(toggle|play|pause|sleep:(off|[0-9]{1,3})|pick:(entry:(world|[0-2])|mix:.{1,64}))$")

    fun install(context: Context, binaryMessenger: BinaryMessenger) {
        val app = context.applicationContext
        // Serial background delivery keeps cover writes, bitmap decoding,
        // widget binder calls and preferences off AudioService's main looper.
        val methods = MethodChannel(
            binaryMessenger, CHANNEL, StandardMethodCodec.INSTANCE,
            binaryMessenger.makeBackgroundTaskQueue(),
        )
        methods.setMethodCallHandler { call, result ->
            when (call.method) {
                "update" -> {
                    prefs(app).edit().putString(STATE, call.argument<String>("state")).apply()
                    refresh(app)
                    result.success(null)
                }
                "cover" -> result.success(
                    writeCover(app, call.argument<String>("key"), call.argument<ByteArray>("bytes")),
                )
                "take" -> result.success(take(app))
                "canPin" -> result.success(canPin(app))
                "pin" -> result.success(requestPin(app))
                else -> result.notImplemented()
            }
        }
        channel = methods
    }

    private fun prefs(context: Context) =
        context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)

    private fun engineAlive() =
        FlutterEngineCache.getInstance().get(AudioServicePlugin.getFlutterEngineId()) != null

    /** A widget tap: queued for the app, which runs it in order. */
    fun dispatch(context: Context, action: String) {
        if (!actionPattern.matches(action)) return
        val app = context.applicationContext
        // A tap on the main looper can arrive while the worker drains taps.
        synchronized(this) {
            val queue = JSONArray(prefs(app).getString(PENDING, "[]"))
            if (queue.length() < MAX_PENDING) queue.put(action)
            prefs(app).edit().putString(PENDING, queue.toString()).apply()
        }
        val methods = channel
        if (engineAlive() && methods != null) {
            methods.invokeMethod("wake", null)
        } else {
            // No app running: start its engine without a window, as a media
            // button would. Its main() reads the queue once the session is ready.
            val engine = AudioServicePlugin.getFlutterEngine(app)
            install(app, engine.dartExecutor.binaryMessenger)
        }
    }

    @Synchronized
    private fun take(context: Context): List<String> {
        val queue = JSONArray(prefs(context).getString(PENDING, "[]"))
        prefs(context).edit().remove(PENDING).apply()
        return (0 until queue.length()).map { queue.getString(it) }
    }

    private fun writeCover(context: Context, key: String?, bytes: ByteArray?): String? {
        if (key == null || bytes == null) return null
        val digest = MessageDigest.getInstance("SHA-1").digest(key.toByteArray())
        val name = "cover-" + digest.take(6).joinToString("") { "%02x".format(it) } + ".png"
        val folder = File(context.filesDir, "widget").apply { mkdirs() }
        folder.listFiles()?.filter { it.name != name }?.forEach { it.delete() }
        val file = File(folder, name)
        file.writeBytes(bytes)
        return file.absolutePath
    }

    private val providers = listOf(PlayerWidgetSmall::class.java, PlayerWidgetMedium::class.java)

    fun refresh(context: Context) {
        val manager = AppWidgetManager.getInstance(context)
        for (provider in providers) {
            val ids = manager.getAppWidgetIds(ComponentName(context, provider))
            for (id in ids) render(context, manager, id, provider == PlayerWidgetMedium::class.java)
        }
    }

    private fun canPin(context: Context) =
        AppWidgetManager.getInstance(context).isRequestPinAppWidgetSupported

    private fun requestPin(context: Context): Boolean {
        val manager = AppWidgetManager.getInstance(context)
        if (!manager.isRequestPinAppWidgetSupported) return false
        return manager.requestPinAppWidget(ComponentName(context, PlayerWidgetSmall::class.java), null, null)
    }

    private class State(json: JSONObject?, context: Context) {
        val status = json?.optString("status", "empty") ?: "empty"
        val title = json?.optString("title").orEmpty()
        val detail = json?.optString("detail").orEmpty()
        val cover = json?.optString("cover").orEmpty()
        val sleepEnd = json?.optLong("sleepEnd", 0) ?: 0
        val sleepLength = json?.optLong("sleepLength", 0) ?: 0
        val picks = json?.optJSONArray("picks")
        private val labels = json?.optJSONObject("labels")
        private val fallback = mapOf(
            "play" to R.string.widget_play,
            "pause" to R.string.widget_pause,
            "open" to R.string.widget_open,
            "empty" to R.string.widget_empty,
            "emptyHint" to R.string.widget_empty_hint,
            "quick" to R.string.widget_quick,
            "sleep" to R.string.widget_sleep,
            "sleepOff" to R.string.widget_sleep_off,
            "sleepIn" to R.string.widget_sleep_in,
            "sleepSet" to R.string.widget_sleep_set,
            "min" to R.string.widget_min,
            "start" to R.string.widget_start,
            "loading" to R.string.widget_loading,
            "error" to R.string.widget_error,
        )
        private val resources = context.resources

        fun label(key: String): String {
            val sent = labels?.optString(key).orEmpty()
            if (sent.isNotEmpty()) return sent
            return fallback[key]?.let { resources.getString(it) } ?: ""
        }
    }

    private fun readState(context: Context): State {
        val raw = prefs(context).getString(STATE, null)
        val json = try {
            raw?.let { JSONObject(it) }
        } catch (_: Exception) {
            null
        }
        return State(json, context)
    }

    fun render(context: Context, manager: AppWidgetManager, id: Int, medium: Boolean) {
        val state = readState(context)
        val views = if (Build.VERSION.SDK_INT >= 31) {
            if (medium) {
                RemoteViews(
                    mapOf(
                        SizeF(250f, 110f) to build(context, state, R.layout.widget_medium, labels = false),
                        SizeF(250f, 200f) to build(context, state, R.layout.widget_medium, labels = true),
                    ),
                )
            } else {
                RemoteViews(
                    mapOf(
                        SizeF(110f, 40f) to build(context, state, R.layout.widget_compact, labels = false, narrow = true),
                        SizeF(110f, 84f) to build(context, state, R.layout.widget_compact, labels = false, narrow = true, titleLines = 2),
                        SizeF(200f, 40f) to build(context, state, R.layout.widget_compact, labels = false),
                        SizeF(110f, 100f) to build(context, state, R.layout.widget_tall, labels = false),
                        SizeF(200f, 100f) to build(context, state, R.layout.widget_tall, labels = false),
                    ),
                )
            }
        } else {
            val options: Bundle = manager.getAppWidgetOptions(id)
            val height = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT, 110)
            val layout = when {
                medium -> R.layout.widget_medium
                height < 100 -> R.layout.widget_compact
                else -> R.layout.widget_tall
            }
            val narrow = layout == R.layout.widget_compact &&
                options.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH, 200) < 200
            build(
                context,
                state,
                layout,
                labels = medium && height >= 200,
                narrow = narrow,
                titleLines = if (narrow && height >= 84) 2 else 1,
            )
        }
        manager.updateAppWidget(id, views)
    }

    /** [narrow] leaves the picture out, so the name of the sound can be read. */
    private fun build(
        context: Context,
        state: State,
        layout: Int,
        labels: Boolean,
        narrow: Boolean = false,
        titleLines: Int = 1,
    ): RemoteViews {
        val views = RemoteViews(context.packageName, layout)
        if (layout == R.layout.widget_compact) {
            views.setViewVisibility(R.id.moon, if (narrow) View.GONE else View.VISIBLE)
            views.setInt(R.id.title, "setMaxLines", titleLines)
        }
        val open = openApp(context)
        views.setOnClickPendingIntent(R.id.body, open)
        // A state saying "playing" from a process that is gone is stale: the
        // sound stopped with it.
        val alive = engineAlive()
        val status = when {
            state.status == "empty" -> "empty"
            !alive && (state.status == "playing" || state.status == "loading") -> "paused"
            else -> state.status
        }
        val timerLeft = state.sleepEnd - System.currentTimeMillis()
        val timing = alive && state.sleepEnd > 0 && timerLeft > 0 && status != "empty"

        val moonSize = (context.resources.displayMetrics.density * 72).toInt()
        val moon = moonBitmap(
            context,
            state.cover.takeIf { status != "empty" && it.isNotEmpty() },
            if (timing && state.sleepLength > 0) timerLeft.toFloat() / state.sleepLength else null,
            moonSize,
        )
        if (moon != null) views.setImageViewBitmap(R.id.moon, moon) else views.setImageViewResource(R.id.moon, R.drawable.widget_moon)

        if (status == "empty") {
            views.setTextViewText(R.id.title, state.label("empty"))
            views.setTextViewText(R.id.detail, state.label("emptyHint"))
            views.setViewVisibility(R.id.pill, View.GONE)
        } else {
            views.setTextViewText(R.id.title, state.title)
            views.setTextViewText(
                R.id.detail,
                when {
                    status == "error" -> state.label("error")
                    status == "loading" -> state.label("loading")
                    timing -> state.label("sleepIn")
                    else -> state.detail
                },
            )
            views.setViewVisibility(R.id.pill, View.VISIBLE)
            val playing = status == "playing" || status == "loading"
            views.setImageViewResource(R.id.pill, if (playing) R.drawable.widget_pause else R.drawable.widget_play)
            views.setContentDescription(
                R.id.pill,
                if (playing) state.label("pause") else "${state.label("play")} ${state.title}",
            )
            views.setOnClickPendingIntent(R.id.pill, action(context, "toggle"))
        }
        if (timing && status != "error" && status != "loading") {
            views.setViewVisibility(R.id.timer, View.VISIBLE)
            views.setChronometer(R.id.timer, SystemClock.elapsedRealtime() + timerLeft, null, true)
            views.setChronometerCountDown(R.id.timer, true)
        } else {
            views.setViewVisibility(R.id.timer, View.GONE)
            views.setChronometer(R.id.timer, SystemClock.elapsedRealtime(), null, false)
        }

        if (layout == R.layout.widget_medium) {
            views.setViewVisibility(R.id.quick_label, if (labels) View.VISIBLE else View.GONE)
            views.setViewVisibility(R.id.sleep_label, if (labels) View.VISIBLE else View.GONE)
            views.setTextViewText(R.id.quick_label, state.label("quick"))
            views.setTextViewText(R.id.sleep_label, state.label("sleep"))
            val tiles = listOf(
                Triple(R.id.pick0, R.id.pick0_title, R.id.pick0_detail),
                Triple(R.id.pick1, R.id.pick1_title, R.id.pick1_detail),
                Triple(R.id.pick2, R.id.pick2_title, R.id.pick2_detail),
            )
            // Before the app has sent its mixes there is nothing true to offer.
            val hasPicks = (state.picks?.length() ?: 0) > 0
            views.setViewVisibility(R.id.picks, if (hasPicks) View.VISIBLE else View.GONE)
            if (!hasPicks) views.setViewVisibility(R.id.quick_label, View.GONE)
            tiles.forEachIndexed { index, (tile, title, detail) ->
                val pick = state.picks?.optJSONObject(index)
                if (pick == null) {
                    views.setViewVisibility(tile, View.INVISIBLE)
                } else {
                    views.setViewVisibility(tile, View.VISIBLE)
                    val name = pick.optString("title")
                    views.setTextViewText(title, name)
                    views.setTextViewText(detail, pick.optString("detail"))
                    views.setContentDescription(tile, state.label("start").replace("{name}", name))
                    views.setOnClickPendingIntent(tile, action(context, "pick:" + pick.optString("id")))
                }
            }
            for ((view, minutes) in listOf(R.id.sleep15 to 15, R.id.sleep30 to 30, R.id.sleep60 to 60)) {
                val text = state.label("min").replace("{n}", "$minutes")
                views.setTextViewText(view, if (labels) text else "$minutes")
                views.setContentDescription(view, state.label("sleepSet").replace("{n}", "$minutes"))
                views.setOnClickPendingIntent(view, action(context, "sleep:$minutes"))
            }
            views.setTextViewText(R.id.sleep_off, state.label("sleepOff"))
            views.setContentDescription(R.id.sleep_off, "${state.label("sleep")}: ${state.label("sleepOff")}")
            views.setOnClickPendingIntent(R.id.sleep_off, action(context, "sleep:off"))
            // "Off" only reads as a control while a timer runs.
            val offColor = context.getColor(if (timing) R.color.widget_ink else R.color.widget_soft)
            views.setTextColor(R.id.sleep_off, offColor)
        }
        return views
    }

    private fun openApp(context: Context): PendingIntent {
        val intent = Intent(context, MainActivity::class.java)
            .setAction(Intent.ACTION_MAIN)
            .addCategory(Intent.CATEGORY_LAUNCHER)
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        return PendingIntent.getActivity(
            context, 0, intent,
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
        )
    }

    private fun action(context: Context, action: String): PendingIntent {
        val intent = Intent(context, PlayerWidgetActions::class.java)
            .setAction(PlayerWidgetActions.ACTION)
            .setData(Uri.fromParts("sonvella-widget", action, null))
            .putExtra(PlayerWidgetActions.EXTRA, action)
        return PendingIntent.getBroadcast(
            context, action.hashCode(), intent,
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
        )
    }

    /** The cover in a circle, with the share of the sleep timer left as a ring. */
    private fun moonBitmap(context: Context, path: String?, fraction: Float?, size: Int): Bitmap? {
        val cover = path?.let { decode(it, size) } ?: return null
        val output = Bitmap.createBitmap(size, size, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(output)
        val ring = size * 0.045f
        val gap = if (fraction != null) ring * 1.6f else 0f
        val inset = ring + gap
        val disc = RectF(inset, inset, size - inset, size - inset)
        val shader = BitmapShader(cover, Shader.TileMode.CLAMP, Shader.TileMode.CLAMP).apply {
            val scale = disc.width() / minOf(cover.width, cover.height)
            setLocalMatrix(android.graphics.Matrix().apply {
                setScale(scale, scale)
                postTranslate(disc.left, disc.top)
            })
        }
        canvas.drawOval(disc, Paint(Paint.ANTI_ALIAS_FLAG or Paint.FILTER_BITMAP_FLAG).apply { this.shader = shader })
        if (fraction != null) {
            val ink = context.getColor(R.color.widget_ink)
            val track = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                style = Paint.Style.STROKE
                strokeWidth = ring
                color = ink
                alpha = 46
            }
            val arc = RectF(ring / 2, ring / 2, size - ring / 2, size - ring / 2)
            canvas.drawOval(arc, track)
            val left = Paint(track).apply {
                alpha = 235
                strokeCap = Paint.Cap.ROUND
            }
            canvas.drawArc(arc, -90f, 360f * fraction.coerceIn(0f, 1f), false, left)
        }
        cover.recycle()
        return output
    }

    private fun decode(path: String, size: Int): Bitmap? {
        val file = File(path)
        if (!file.isFile) return null
        val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
        BitmapFactory.decodeFile(path, bounds)
        var sample = 1
        while (bounds.outWidth / (sample * 2) >= size && bounds.outHeight / (sample * 2) >= size) sample *= 2
        return BitmapFactory.decodeFile(path, BitmapFactory.Options().apply { inSampleSize = sample })
    }
}

class PlayerWidgetSmall : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        for (id in ids) PlayerWidgets.render(context, manager, id, medium = false)
    }

    override fun onAppWidgetOptionsChanged(context: Context, manager: AppWidgetManager, id: Int, options: Bundle) {
        PlayerWidgets.render(context, manager, id, medium = false)
    }
}

class PlayerWidgetMedium : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        for (id in ids) PlayerWidgets.render(context, manager, id, medium = true)
    }

    override fun onAppWidgetOptionsChanged(context: Context, manager: AppWidgetManager, id: Int, options: Bundle) {
        PlayerWidgets.render(context, manager, id, medium = true)
    }
}

/** Receives widget taps (play/pause, a mix, the sleep timer) and hands them to the app. */
class PlayerWidgetActions : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != ACTION) return
        val action = intent.getStringExtra(EXTRA) ?: return
        PlayerWidgets.dispatch(context, action)
    }

    companion object {
        const val ACTION = "studio.sonvella.sonvella.PLAYER_WIDGET"
        const val EXTRA = "action"
    }
}
