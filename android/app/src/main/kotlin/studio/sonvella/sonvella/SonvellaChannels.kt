package studio.sonvella.sonvella

import android.content.Context
import io.flutter.embedding.engine.dart.DartExecutor
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel

/**
 * The app's own channels. They belong to the engine, not to the window: the
 * engine may start without one and outlive it. `EngineHookPlugin` calls
 * [attach] before `main()` runs, whatever started the engine. The few calls
 * that need a window ask [activity].
 */
internal object SonvellaChannels {
    /** The window that shows the app now, if any. Main thread. */
    var activity: MainActivity? = null
        private set

    private class Engine(val store: StoreContentBridge, val notifications: MethodChannel)

    private val engines = HashMap<BinaryMessenger, Engine>()

    fun attach(app: Context, binding: BinaryMessenger) {
        val messenger = messengerOf(binding)
        val notifications = MethodChannel(messenger, "studio.sonvella/playback-notifications")
        notifications.setMethodCallHandler { call, result ->
            when (call.method) {
                "begin" -> result.success(activity?.beginPlaybackNotificationPrompt() ?: false)
                "request" -> {
                    activity?.requestPlaybackNotifications()
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
        engines[messenger] = Engine(StoreContentBridge(app, messenger) { activity }, notifications)
        PlayerWidgets.install(app, messenger)
    }

    fun detach(binding: BinaryMessenger) {
        val messenger = messengerOf(binding)
        engines.remove(messenger)?.run {
            store.close()
            notifications.setMethodCallHandler(null)
        }
        PlayerWidgets.uninstall(messenger)
    }

    fun show(window: MainActivity) {
        activity = window
    }

    /** A new window may have taken over before the old one ends. */
    fun hide(window: MainActivity) {
        if (activity === window) activity = null
    }

    /** Plugins get the executor; [PlayerWidgets] compares what it wraps. */
    private fun messengerOf(binding: BinaryMessenger) =
        (binding as? DartExecutor)?.binaryMessenger ?: binding
}
