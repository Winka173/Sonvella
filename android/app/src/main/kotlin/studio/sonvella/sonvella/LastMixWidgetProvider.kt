package studio.sonvella.sonvella

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.util.SizeF
import android.view.KeyEvent
import android.view.View
import android.widget.RemoteViews
import com.ryanheise.audioservice.MediaButtonReceiver
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel

class LastMixWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        for (id in ids) render(context, manager, id)
    }

    override fun onAppWidgetOptionsChanged(
        context: Context,
        manager: AppWidgetManager,
        id: Int,
        options: Bundle,
    ) = render(context, manager, id)

    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        when (intent.action) {
            Intent.ACTION_LOCALE_CHANGED -> refresh(context)
            pauseAction -> {
                if (playingInProcess) {
                    context.sendBroadcast(
                        Intent(Intent.ACTION_MEDIA_BUTTON)
                            .setClass(context, MediaButtonReceiver::class.java)
                            .putExtra(Intent.EXTRA_KEY_EVENT, KeyEvent(KeyEvent.ACTION_DOWN, KeyEvent.KEYCODE_MEDIA_PAUSE)),
                    )
                } else {
                    // A previous process can leave a stale Stop view in the launcher.
                    refresh(context)
                }
            }
        }
    }

    companion object {
        private const val prefsName = "sonvella.last_mix_widget"
        private const val pauseAction = "studio.sonvella.sonvella.widget.PAUSE"
        private const val channelName = "studio.sonvella/last-mix-widget"
        private const val playLink = "sonvella://launcher/widget/play-last-mix"
        private const val chooseLink = "sonvella://launcher/library"
        private const val pendingFlags = PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
        private var playingInProcess = false
        private var pendingLaunch: String? = null

        fun acceptLaunch(intent: Intent, messenger: BinaryMessenger?) {
            val link = intent.dataString
            if (intent.action != Intent.ACTION_VIEW || (link != playLink && link != chooseLink)) return
            pendingLaunch = link
            if (messenger != null) MethodChannel(messenger, channelName).invokeMethod("launchAvailable", null)
        }

        fun connect(context: Context, messenger: BinaryMessenger) {
            // Use the app context so updates continue while the audio engine outlives the activity.
            MethodChannel(messenger, channelName).setMethodCallHandler { call, result ->
                when (call.method) {
                    "takeLaunchLink" -> {
                        val link = pendingLaunch
                        pendingLaunch = null
                        result.success(link)
                    }
                    "setState" -> {
                        val playing = call.argument<Boolean>("playing") == true
                        playingInProcess = playing
                        context.getSharedPreferences(prefsName, Context.MODE_PRIVATE).edit()
                            .putString("mixName", call.argument<String>("mixName"))
                            .putBoolean("playing", playing)
                            .apply()
                        refresh(context)
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
        }

        private fun refresh(context: Context) {
            val manager = AppWidgetManager.getInstance(context)
            val provider = ComponentName(context, LastMixWidgetProvider::class.java)
            for (id in manager.getAppWidgetIds(provider)) render(context, manager, id)
        }

        private fun render(context: Context, manager: AppWidgetManager, id: Int) {
            val prefs = context.getSharedPreferences(prefsName, Context.MODE_PRIVATE)
            val mixName = prefs.getString("mixName", null)
            val playing = playingInProcess && prefs.getBoolean("playing", false)
            val options = manager.getAppWidgetOptions(id)
            val largeText = context.resources.configuration.fontScale >= 1.6f
            val actionLabel = when {
                playing -> R.string.widget_stop
                mixName == null -> R.string.widget_choose_mix
                else -> R.string.widget_play
            }
            val action = if (playing) {
                PendingIntent.getBroadcast(
                    context, 0, Intent(context, LastMixWidgetProvider::class.java).setAction(pauseAction), pendingFlags,
                )
            } else {
                open(context, if (mixName == null) chooseLink else playLink)
            }
            val title = mixName ?: context.getString(R.string.widget_choose_mix)
            val label = context.getString(actionLabel)
            fun view(layout: Int, showMark: Boolean, titleLines: Int) = RemoteViews(context.packageName, layout).apply {
                setTextViewText(R.id.widget_mix_name, title)
                setInt(R.id.widget_mix_name, "setMaxLines", titleLines)
                setViewVisibility(R.id.widget_playing, if (playing) View.VISIBLE else View.GONE)
                setViewVisibility(R.id.widget_mark, if (showMark) View.VISIBLE else View.GONE)
                setImageViewResource(R.id.widget_action, if (playing) R.drawable.widget_stop else R.drawable.widget_play)
                setContentDescription(R.id.widget_action, label)
                setOnClickPendingIntent(R.id.widget_action, action)
                setOnClickPendingIntent(R.id.widget_root, if (mixName == null && !playing) action else null)
            }

            val sideMark = !largeText && options.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH) >= 126
            val compact = view(R.layout.last_mix_widget, sideMark, if (playing) 1 else 2)
            val tall = view(R.layout.last_mix_widget_stacked, true, 2)
            val stackedHeight = 98f
            val tallHeight = if (largeText) 175f else 142f
            val views = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                val layouts = mutableMapOf(SizeF(1f, 1f) to compact, SizeF(1f, tallHeight) to tall)
                if (largeText) {
                    layouts[SizeF(1f, stackedHeight)] = view(R.layout.last_mix_widget_stacked, false, if (playing) 1 else 2)
                }
                RemoteViews(layouts)
            } else {
                val height = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_HEIGHT)
                when {
                    height >= tallHeight -> tall
                    largeText && height >= stackedHeight -> view(R.layout.last_mix_widget_stacked, false, if (playing) 1 else 2)
                    else -> compact
                }
            }
            manager.updateAppWidget(id, views)
        }

        private fun open(context: Context, link: String): PendingIntent = PendingIntent.getActivity(
            context, 0,
            Intent(Intent.ACTION_VIEW, Uri.parse(link), context, MainActivity::class.java)
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP),
            pendingFlags,
        )
    }
}
