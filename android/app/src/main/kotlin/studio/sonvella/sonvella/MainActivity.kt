package studio.sonvella.sonvella

import android.Manifest
import android.content.pm.PackageManager
import android.os.Build
import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : AudioServiceActivity() {
    private var storeContent: StoreContentBridge? = null
    private var playbackNotifications: MethodChannel? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        storeContent = StoreContentBridge(this, flutterEngine.dartExecutor.binaryMessenger)
        playbackNotifications = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "studio.sonvella/playback-notifications"
        ).also { channel ->
            channel.setMethodCallHandler { call, result ->
                when (call.method) {
                    "begin" -> result.success(beginPlaybackNotificationPrompt())
                    "request" -> {
                        if (canRequestPlaybackNotifications()) {
                            requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), 41)
                        }
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
        }
        // Not removed in cleanUpFlutterEngine: the engine outlives the activity
        // while sound plays, and the widgets keep following it.
        PlayerWidgets.install(this, flutterEngine.dartExecutor.binaryMessenger)
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        playbackNotifications?.setMethodCallHandler(null)
        playbackNotifications = null
        storeContent?.close()
        storeContent = null
        super.cleanUpFlutterEngine(flutterEngine)
    }

    // A background widget or media button may also start the audio engine.
    private fun canRequestPlaybackNotifications() =
        Build.VERSION.SDK_INT >= 33 && hasWindowFocus() &&
            checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED

    private fun beginPlaybackNotificationPrompt(): Boolean {
        if (!canRequestPlaybackNotifications()) return false
        val preferences = getPreferences(MODE_PRIVATE)
        val asked = "playback_notifications_requested"
        if (preferences.getBoolean(asked, false)) return false
        preferences.edit().putBoolean(asked, true).apply()
        return true
    }
}
