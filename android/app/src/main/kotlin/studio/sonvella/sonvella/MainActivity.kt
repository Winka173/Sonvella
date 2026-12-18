package studio.sonvella.sonvella

import android.Manifest
import android.content.pm.PackageManager
import android.app.AlertDialog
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
                if (call.method == "request") {
                    requestPlaybackNotifications()
                    result.success(null)
                } else {
                    result.notImplemented()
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

    private fun requestPlaybackNotifications() {
        // A background widget or media button may also start the audio engine.
        if (Build.VERSION.SDK_INT < 33 || !hasWindowFocus()) return
        val permission = Manifest.permission.POST_NOTIFICATIONS
        if (checkSelfPermission(permission) == PackageManager.PERMISSION_GRANTED) return
        val preferences = getPreferences(MODE_PRIVATE)
        val asked = "playback_notifications_requested"
        if (preferences.getBoolean(asked, false)) return
        preferences.edit().putBoolean(asked, true).apply()
        // Say why before the system asks, and what is lost if it is refused.
        AlertDialog.Builder(this)
            .setTitle(R.string.notify_title)
            .setMessage(R.string.notify_body)
            .setPositiveButton(R.string.notify_allow) { _, _ ->
                requestPermissions(arrayOf(permission), 41)
            }
            .setNegativeButton(R.string.notify_later, null)
            .show()
    }
}
