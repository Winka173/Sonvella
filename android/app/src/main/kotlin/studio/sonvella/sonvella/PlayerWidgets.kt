package studio.sonvella.sonvella

import android.app.NotificationManager
import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.BroadcastReceiver
import android.content.ComponentCallbacks
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.res.Configuration
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.BitmapShader
import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.RectF
import android.graphics.Shader
import android.graphics.Typeface
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import android.text.StaticLayout
import android.text.TextPaint
import android.text.format.DateUtils
import android.util.SizeF
import android.util.TypedValue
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
import java.lang.ref.WeakReference
import java.security.MessageDigest
import java.text.BreakIterator
import kotlin.math.ceil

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

    /** As in `initializeMediaTransport` (lib/media_transport.dart). */
    private const val PLAYBACK_CHANNEL = "studio.sonvella.sonvella.playback"

    private var channel: MethodChannel? = null

    /** The engine [channel] speaks to. Another may have replaced it since. */
    private var installedOn = WeakReference<BinaryMessenger>(null)

    /**
     * The engine the state came from. One saved before a restart of the
     * phone, or by an engine that is gone, may say "playing" while nothing
     * plays, even though the system has started the audio engine again for
     * its media controls.
     */
    @Volatile
    private var stateFrom = WeakReference<BinaryMessenger>(null)

    private val actionPattern =
        Regex("^(toggle|play|pause|sleep:(off|[0-9]{1,3})|pick:(entry:(world|[0-2])|mix:.{1,64}))$")

    private var fontScale = 0f

    /** What fits a widget depends on the text size: draw them again with it. */
    private fun followTextSize(app: Context) {
        if (fontScale != 0f) return
        fontScale = app.resources.configuration.fontScale
        app.registerComponentCallbacks(object : ComponentCallbacks {
            override fun onConfigurationChanged(newConfig: Configuration) {
                if (newConfig.fontScale == fontScale) return
                fontScale = newConfig.fontScale
                Thread { refresh(app) }.start()
            }

            @Deprecated("Nothing is held here")
            override fun onLowMemory() = Unit
        })
    }

    fun install(context: Context, binaryMessenger: BinaryMessenger) {
        val app = context.applicationContext
        followTextSize(app)
        // Serial background delivery keeps cover writes, bitmap decoding,
        // widget binder calls and preferences off AudioService's main looper.
        val methods = MethodChannel(
            binaryMessenger, CHANNEL, StandardMethodCodec.INSTANCE,
            binaryMessenger.makeBackgroundTaskQueue(),
        )
        methods.setMethodCallHandler { call, result ->
            when (call.method) {
                "update" -> {
                    stateFrom = WeakReference(binaryMessenger)
                    prefs(app).edit().putString(STATE, call.argument<String>("state")).apply()
                    nameNotifications(app)
                    refresh(app)
                    // Sound just started or stopped, so the media session exists.
                    Handler(Looper.getMainLooper()).post { MediaKeys.install() }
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
        installedOn = WeakReference(binaryMessenger)
    }

    /**
     * audio_service names the notification channel once, when it makes it;
     * Android's settings show it, so it follows the app's language.
     */
    private fun nameNotifications(app: Context) {
        val name = readState(app).label("player")
        if (Build.VERSION.SDK_INT < 26 || name.isEmpty()) return
        val manager = app.getSystemService(NotificationManager::class.java) ?: return
        val playback = manager.getNotificationChannel(PLAYBACK_CHANNEL) ?: return
        if (playback.name?.toString() == name) return
        playback.name = name
        manager.createNotificationChannel(playback)
    }

    private fun prefs(context: Context) =
        context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)

    private fun messenger(): BinaryMessenger? =
        FlutterEngineCache.getInstance().get(AudioServicePlugin.getFlutterEngineId())
            ?.dartExecutor?.binaryMessenger

    private fun engineAlive() = messenger() != null

    /** The widgets speak to the engine that runs now. */
    fun attached() = messenger().let { it != null && it === installedOn.get() }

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
        // A new engine's main() reads the queue once the session is ready.
        if (wake(app)) return
        channel?.invokeMethod("wake", null)
        // An app the system just thawed may miss the first call.
        Handler(Looper.getMainLooper()).postDelayed({
            if (prefs(app).contains(PENDING)) channel?.invokeMethod("wake", null)
        }, 2_000)
    }

    /**
     * No app running: starts its engine without a window. False if it ran:
     * the system may have started it alone (for its media controls after a
     * restart), or in place of the one the widgets spoke to.
     */
    fun wake(context: Context): Boolean {
        val ran = engineAlive()
        if (attached()) return false
        val app = context.applicationContext
        install(app, AudioServicePlugin.getFlutterEngine(app).dartExecutor.binaryMessenger)
        return !ran
    }

    fun running() = engineAlive()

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

        /** The app's language may read the other way than the phone's. */
        val direction = when {
            json == null || !json.has("rtl") -> View.LAYOUT_DIRECTION_LOCALE
            json.optBoolean("rtl") -> View.LAYOUT_DIRECTION_RTL
            else -> View.LAYOUT_DIRECTION_LTR
        }
        private val labels = json?.optJSONObject("labels")
        private val fallback = mapOf(
            "player" to R.string.widget_small_label,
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
        val status = statusOf(state)
        val moon = moonOf(context, state, status)
        val faces = if (medium) mediumFaces(context, state) else smallFaces(context, state)
        fun draw(face: Face) = build(context, state, status, moon, face)
        val views = if (Build.VERSION.SDK_INT >= 31) {
            // The words are measured for the exact sizes the launcher shows; the
            // faces stay for a size it has not reported. RemoteViews takes 16.
            @Suppress("DEPRECATION")
            val shown = manager.getAppWidgetOptions(id)
                .getParcelableArrayList<SizeF>(AppWidgetManager.OPTION_APPWIDGET_SIZES).orEmpty()
            val sized = faces.associateBy { SizeF(it.width, it.height) }.toMutableMap()
            for (size in shown.distinct().take(16 - sized.size)) {
                val face = faces.lastOrNull { it.width <= size.width + 1 && it.height <= size.height + 1 } ?: continue
                sized[size] = face.at(size.width)
            }
            RemoteViews(sized.mapValues { draw(it.value) })
        } else {
            val options: Bundle = manager.getAppWidgetOptions(id)
            fun fit(width: String, height: String): Face {
                val w = options.getInt(width, 0)
                val h = options.getInt(height, 0)
                if (w == 0 || h == 0) return faces.first { it.width <= 110f || medium }
                return faces.lastOrNull { it.width <= w && it.height <= h }?.at(w.toFloat()) ?: faces.first()
            }
            val upright = fit(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH, AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT)
            val sideways = fit(AppWidgetManager.OPTION_APPWIDGET_MAX_WIDTH, AppWidgetManager.OPTION_APPWIDGET_MIN_HEIGHT)
            RemoteViews(draw(sideways), draw(upright))
        }
        manager.updateAppWidget(id, views)
    }

    /** What fits from [width] x [height] dp up. The button never gives way. */
    private class Face(
        val width: Float,
        val height: Float,
        val layout: Int,
        /** Leaves the picture out, so the name of the sound can be read. */
        val narrow: Boolean = false,
        val titleLines: Int = 1,
        val detail: Boolean = true,
        val labels: Boolean = false,
        val picks: Boolean = true,
        val sleep: Boolean = true,
    ) {
        /** The same face on a widget [width] dp wide. */
        fun at(width: Float) = Face(width, height, layout, narrow, titleLines, detail, labels, picks, sleep)

        /** The dp the words get. Paddings and fixed parts are those of the layouts. */
        fun words(empty: Boolean): Float {
            val pill = if (empty) 0f else 48f
            return when (layout) {
                R.layout.widget_tall -> width - 28f
                R.layout.widget_medium -> width - 24f - 44f - 12f - 8f - pill
                else -> width - 20f - 8f - pill - if (narrow) 0f else 56f
            }
        }
    }

    private fun paint(context: Context, sp: Float, serif: Boolean = false, tabular: Boolean = false) =
        TextPaint(Paint.ANTI_ALIAS_FLAG).apply {
            val resources = context.resources
            textSize = TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_SP, sp, resources.displayMetrics)
            if (serif) typeface = Typeface.SERIF
            if (tabular) fontFeatureSettings = "tnum"
            // The system's bold text setting widens every line.
            if (Build.VERSION.SDK_INT >= 31 && resources.configuration.fontWeightAdjustment in 1..1000) {
                typeface = Typeface.create(typeface ?: Typeface.DEFAULT, Typeface.BOLD)
            }
        }

    private fun textWidth(context: Context, text: String, sp: Float, tabular: Boolean = false) =
        ceil(paint(context, sp, tabular = tabular).measureText(text)) / context.resources.displayMetrics.density

    /** The largest size from [sp] down to [least] at which [fits]; null when none does. */
    private fun shrink(sp: Float, least: Float, fits: (Float) -> Boolean): Float? =
        generateSequence(sp) { it - 0.5f }.takeWhile { it >= least }.firstOrNull(fits)

    /**
     * The size and lines for a name in [width] dp: whole if it can be, else
     * ending in an ellipsis, and never broken inside a word.
     */
    private fun fitTitle(context: Context, text: String, width: Float, lines: Int): Pair<Float, Int> {
        val px = (width * context.resources.displayMetrics.density).toInt().coerceAtLeast(1)
        val words = BreakIterator.getLineInstance().apply { setText(text) }
        fun layout(sp: Float) =
            StaticLayout.Builder.obtain(text, 0, text.length, paint(context, sp, serif = true), px).build()
        fun StaticLayout.wholeWords(count: Int) =
            (0 until count).all { getLineEnd(it).let { end -> end >= text.length || words.isBoundary(end) } }
        shrink(TITLE_SP, TITLE_LEAST_SP) { sp ->
            layout(sp).let { it.lineCount <= lines && it.wholeWords(it.lineCount) }
        }?.let { return it to lines }
        // Too long: the last line ends in an ellipsis, the ones above it stay whole.
        for (whole in if (lines > 1) listOf(lines, lines - 1) else emptyList()) {
            shrink(TITLE_SP, TITLE_LEAST_SP) { sp ->
                layout(sp).let { it.wholeWords(minOf(it.lineCount, whole)) }
            }?.let { return it to lines }
        }
        return TITLE_SP to 1
    }

    /**
     * The size of the countdown in [width] dp and whether "Sleeps in" stands
     * before it. The time is never cut: it shrinks a little, then stands alone,
     * then shrinks as far as it must.
     */
    private fun fitTimer(context: Context, prefix: String, left: Long, width: Float): Pair<Float, Boolean> {
        val time = DateUtils.formatElapsedTime(left / 1000)
        fun clock(sp: Float) = textWidth(context, time, sp, tabular = true)
        shrink(DETAIL_SP, DETAIL_LEAST_SP) { sp -> textWidth(context, prefix, sp) + 4f + clock(sp) <= width }
            ?.let { return it to true }
        return (shrink(DETAIL_SP, 4f) { sp -> 4f + clock(sp) <= width } ?: 4f) to false
    }

    private const val TITLE_SP = 17f
    private const val TITLE_LEAST_SP = 13f
    private const val DETAIL_SP = 13f
    private const val DETAIL_LEAST_SP = 9.5f
    private const val CHIP_SP = 14f

    /**
     * The height in dp of one line of [text] as the widget draws it: the font
     * size setting and tall scripts (Thai, Urdu) count.
     */
    private fun lineHeight(context: Context, text: String, sp: Float, serif: Boolean = false): Float {
        val metrics = context.resources.displayMetrics
        val paint = paint(context, sp, serif)
        val line = text.replace('\n', ' ').ifEmpty { "A" }
        val layout = StaticLayout.Builder.obtain(line, 0, line.length, paint, 1 shl 20)
            .apply { if (Build.VERSION.SDK_INT >= 28) setUseLineSpacingFromFallbacks(true) }
            .build()
        return layout.height / metrics.density
    }

    private fun titleHeight(context: Context, state: State) =
        lineHeight(context, if (state.status == "empty") state.label("empty") else state.title, 17f, serif = true)

    private fun detailHeight(context: Context, state: State) =
        listOf(state.detail, state.label("emptyHint"), state.label("sleepIn"))
            .maxOf { lineHeight(context, it, 13f) }

    /** Smallest first. Paddings and fixed parts are those of the layouts. */
    private fun smallFaces(context: Context, state: State): List<Face> {
        val title = titleHeight(context, state)
        val detail = detailHeight(context, state)
        val compact = R.layout.widget_compact
        val tall = R.layout.widget_tall
        val tallOne = 28f + 56f + 4f + title + detail
        val both = maxOf(49f, title + detail)
        val twoLines = maxOf(84f, 20f + 2 * title + detail)
        return listOf(110f, 200f).flatMap { width ->
            val narrow = width < 200f
            listOfNotNull(
                Face(width, 40f, compact, narrow, detail = false),
                Face(width, both, compact, narrow),
                Face(width, twoLines, compact, narrow, titleLines = 2).takeIf { twoLines < tallOne },
                Face(width, tallOne, tall),
                Face(width, tallOne + title, tall, titleLines = 2),
            )
        }
    }

    private fun mediumFaces(context: Context, state: State): List<Face> {
        val layout = R.layout.widget_medium
        val row = 24f + maxOf(48f, titleHeight(context, state) + detailHeight(context, state))
        val sleep = 8f + 40f
        val picks = 6f + 44f
        val labels = 8f + lineHeight(context, state.label("quick"), 12f)
        return listOf(
            Face(250f, 40f, layout, picks = false, sleep = false),
            Face(250f, row + sleep, layout, picks = false),
            Face(250f, row + sleep + picks, layout),
            Face(250f, maxOf(200f, row + sleep + picks + labels), layout, labels = true),
        )
    }

    // A state saying "playing" from a process that is gone is stale: the
    // sound stopped with it.
    private fun live() = messenger().let { it != null && it === stateFrom.get() }

    private fun statusOf(state: State) = when {
        state.status == "empty" -> "empty"
        !live() && (state.status == "playing" || state.status == "loading") -> "paused"
        else -> state.status
    }

    private fun timeLeft(state: State, status: String): Long? =
        (state.sleepEnd - System.currentTimeMillis())
            .takeIf { live() && state.sleepEnd > 0 && it > 0 && status != "empty" }

    private fun moonOf(context: Context, state: State, status: String): Bitmap? {
        val left = timeLeft(state, status)
        return moonBitmap(
            context,
            state.cover.takeIf { status != "empty" && it.isNotEmpty() },
            if (left != null && state.sleepLength > 0) left.toFloat() / state.sleepLength else null,
            (context.resources.displayMetrics.density * 72).toInt(),
        )
    }

    private fun build(
        context: Context,
        state: State,
        status: String,
        moon: Bitmap?,
        face: Face,
    ): RemoteViews {
        val layout = face.layout
        val labels = face.labels
        val views = RemoteViews(context.packageName, layout)
        views.setInt(android.R.id.background, "setLayoutDirection", state.direction)
        // A little less than the layout gives, for a launcher that rounds.
        val words = face.words(status == "empty") - 1f
        val name = if (status == "empty") state.label("empty") else state.title
        val (titleSp, titleLines) = fitTitle(context, name, words, face.titleLines)
        views.setInt(R.id.title, "setMaxLines", titleLines)
        views.setTextViewTextSize(R.id.title, TypedValue.COMPLEX_UNIT_SP, titleSp)
        if (layout == R.layout.widget_compact) {
            views.setViewVisibility(R.id.moon, if (face.narrow) View.GONE else View.VISIBLE)
            views.setViewVisibility(R.id.status, if (face.detail) View.VISIBLE else View.GONE)
        }
        val open = openApp(context)
        views.setOnClickPendingIntent(R.id.body, open)
        val timerLeft = timeLeft(state, status) ?: 0L
        val timing = timerLeft > 0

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
            // What the button says, not "the other one": two taps that wait for
            // a sleeping app would start the sound and stop it at once.
            views.setOnClickPendingIntent(R.id.pill, action(context, if (playing) "pause" else "play"))
        }
        val counting = timing && status != "error" && status != "loading"
        val (timerSp, prefixed) =
            if (counting) fitTimer(context, state.label("sleepIn"), timerLeft, words) else DETAIL_SP to true
        views.setTextViewTextSize(R.id.detail, TypedValue.COMPLEX_UNIT_SP, timerSp)
        views.setTextViewTextSize(R.id.timer, TypedValue.COMPLEX_UNIT_SP, timerSp)
        views.setViewVisibility(R.id.detail, if (prefixed) View.VISIBLE else View.GONE)
        // Without the words on screen, a screen reader still says what it counts.
        val minutes = (timerLeft + 59_999) / 60_000
        views.setContentDescription(
            R.id.status,
            if (prefixed) null else "${state.label("sleepIn")} ${state.label("min").replace("{n}", "$minutes")}",
        )
        if (counting) {
            views.setViewVisibility(R.id.timer, View.VISIBLE)
            views.setChronometer(R.id.timer, SystemClock.elapsedRealtime() + timerLeft, null, true)
            views.setChronometerCountDown(R.id.timer, true)
        } else {
            views.setViewVisibility(R.id.timer, View.GONE)
            views.setChronometer(R.id.timer, SystemClock.elapsedRealtime(), null, false)
        }

        if (layout == R.layout.widget_medium) {
            views.setViewVisibility(R.id.quick_label, if (labels) View.VISIBLE else View.GONE)
            views.setTextViewText(R.id.quick_label, state.label("quick"))
            views.setTextViewText(R.id.sleep_label, state.label("sleep"))
            val tiles = listOf(
                Triple(R.id.pick0, R.id.pick0_title, R.id.pick0_detail),
                Triple(R.id.pick1, R.id.pick1_title, R.id.pick1_detail),
                Triple(R.id.pick2, R.id.pick2_title, R.id.pick2_detail),
            )
            // Before the app has sent its mixes there is nothing true to offer.
            val hasPicks = face.picks && (state.picks?.length() ?: 0) > 0
            views.setViewVisibility(R.id.sleep_row, if (face.sleep) View.VISIBLE else View.GONE)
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
            val chips = listOf(R.id.sleep15 to 15, R.id.sleep30 to 30, R.id.sleep60 to 60)
            fun chipText(minutes: Int, unit: Boolean) =
                if (unit) state.label("min").replace("{n}", "$minutes") else "$minutes"
            fun chipsFit(label: Boolean, unit: Boolean, sp: Float): Boolean {
                val beside = if (label) textWidth(context, state.label("sleep"), 12f) + 8f else 0f
                val each = (face.width - 24f - 18f - beside) / 4 - 4f
                return (chips.map { chipText(it.second, unit) } + state.label("sleepOff"))
                    .all { textWidth(context, it, sp, tabular = true) <= each }
            }
            // "15 min" beside the label, then "15", then "15" without the label.
            val unit = labels && chipsFit(label = true, unit = true, CHIP_SP)
            val sleepLabel = labels && (unit || chipsFit(label = true, unit = false, CHIP_SP))
            val chipSp = shrink(CHIP_SP, 9f) { chipsFit(sleepLabel, unit, it) } ?: 9f
            views.setViewVisibility(R.id.sleep_label, if (sleepLabel) View.VISIBLE else View.GONE)
            for (view in chips.map { it.first } + R.id.sleep_off) {
                views.setTextViewTextSize(view, TypedValue.COMPLEX_UNIT_SP, chipSp)
            }
            // As in the app: a timer needs something that plays.
            val playing = status == "playing" || status == "loading"
            for ((view, minutes) in chips) {
                views.setBoolean(view, "setEnabled", playing)
                views.setTextColor(view, context.getColor(if (playing) R.color.widget_ink else R.color.widget_soft))
                views.setTextViewText(view, chipText(minutes, unit))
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
