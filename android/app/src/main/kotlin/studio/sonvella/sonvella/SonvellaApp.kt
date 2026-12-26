package studio.sonvella.sonvella

import android.app.Application
import android.content.Intent
import android.content.ServiceConnection
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import android.util.Log
import com.ryanheise.audioservice.AudioService
import io.flutter.embedding.engine.plugins.FlutterPlugin.FlutterPluginBinding
import studio.sonvella.engine.EngineHookPlugin

/**
 * Gives every engine the app's channels before its `main()` runs
 * ([SonvellaChannels]), and keeps audio_service from rebuilding itself without end (MINH41-01).
 *
 * The plugin's engine binds its own service from here, and lets go when the
 * engine is destroyed, which the service does as it is destroyed. When some
 * other client (Bluetooth lists the media apps after a restart, System UI for
 * its media controls) lets go just as that first binding arrives, Android
 * makes a second service for the binding. The first one, ending, destroys the
 * engine, and with it the only binding the second one has: the second ends the
 * same way, and so on, a new engine each time, until a window opens.
 *
 * Letting go a little later breaks this: the next engine has bound the new
 * service by then. Whatever starts it, a service that keeps being let go is
 * held for a minute, so it cannot be rebuilt more often than that.
 */
class SonvellaApp : Application(), EngineHookPlugin.Host {
    override fun onEngineAttached(binding: FlutterPluginBinding) =
        SonvellaChannels.attach(this, binding.binaryMessenger)

    override fun onEngineDetached(binding: FlutterPluginBinding) =
        SonvellaChannels.detach(binding.binaryMessenger)

    override fun bindService(service: Intent, conn: ServiceConnection, flags: Int): Boolean {
        if (service.component?.className == AudioService::class.java.name) {
            synchronized(own) { own.add(conn) }
        }
        return super.bindService(service, conn, flags)
    }

    override fun unbindService(conn: ServiceConnection) {
        if (!synchronized(own) { own.remove(conn) }) return super.unbindService(conn)
        val now = SystemClock.elapsedRealtime()
        released.removeAll { now - it > WINDOW_MS }
        released.add(now)
        val often = released.size > MOST
        if (often) {
            Log.w(
                "Sonvella",
                "Audio service let go by its own engine ${released.size} times in a minute " +
                    "(another engine runs: ${PlayerWidgets.running()}): held for a minute",
            )
        }
        main.postDelayed({
            // Behind what is queued already: on a slow phone the new service,
            // whose engine binds it, may only start now.
            main.post { letGo(conn) }
        }, if (often) WINDOW_MS else LINGER_MS)
    }

    private fun letGo(conn: ServiceConnection) {
        try {
            super.unbindService(conn)
        } catch (_: IllegalArgumentException) {
            // It never bound.
        }
    }

    private companion object {
        const val LINGER_MS = 3_000L
        const val WINDOW_MS = 60_000L
        const val MOST = 3
        val main = Handler(Looper.getMainLooper())
        val own = HashSet<ServiceConnection>()

        /** When the engine let go lately. Main thread, like the plugin. */
        val released = ArrayList<Long>()
    }
}
