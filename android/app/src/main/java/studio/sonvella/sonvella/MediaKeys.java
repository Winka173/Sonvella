package studio.sonvella.sonvella;

import android.content.Context;
import android.content.Intent;
import android.support.v4.media.session.MediaSessionCompat;
import android.util.Log;
import android.view.KeyEvent;
import com.ryanheise.audioservice.AudioService;
import com.ryanheise.audioservice.MediaButtonReceiver;
import java.lang.ref.WeakReference;
import java.lang.reflect.Field;

/**
 * Pause pauses and Play plays. audio_service turns both keys of a headset, a
 * car or a keyboard into one "click" that toggles, so Pause started a paused
 * sound. Its callback is set in private, hence the reflection
 * (proguard-rules.pro keeps the two fields). Java, because Kotlin cannot
 * extend another class's inner class.
 */
final class MediaKeys extends AudioService.MediaSessionCallback {
    private static WeakReference<AudioService> installed = new WeakReference<>(null);

    private MediaKeys(AudioService service) {
        service.super();
    }

    /** Main thread. Does nothing before the service runs or when done. */
    static void install() {
        try {
            Field instance = AudioService.class.getDeclaredField("instance");
            instance.setAccessible(true);
            AudioService service = (AudioService) instance.get(null);
            if (service == null || service == installed.get()) return;
            Field session = AudioService.class.getDeclaredField("mediaSession");
            session.setAccessible(true);
            MediaSessionCompat media = (MediaSessionCompat) session.get(service);
            if (media == null) return;
            media.setCallback(new MediaKeys(service));
            installed = new WeakReference<>(service);
        } catch (ReflectiveOperationException error) {
            Log.w("Sonvella", "Media keys keep toggling", error);
        }
    }

    @SuppressWarnings("deprecation")
    private static KeyEvent keyOf(Intent intent) {
        return intent == null ? null : (KeyEvent) intent.getParcelableExtra(Intent.EXTRA_KEY_EVENT);
    }

    @Override
    public boolean onMediaButtonEvent(Intent intent) {
        KeyEvent key = keyOf(intent);
        int code = key == null ? KeyEvent.KEYCODE_UNKNOWN : key.getKeyCode();
        if (code != KeyEvent.KEYCODE_MEDIA_PLAY && code != KeyEvent.KEYCODE_MEDIA_PAUSE) {
            return super.onMediaButtonEvent(intent);
        }
        if (key.getAction() == KeyEvent.ACTION_DOWN && key.getRepeatCount() == 0) {
            if (code == KeyEvent.KEYCODE_MEDIA_PLAY) onPlay(); else onPause();
        }
        return true;
    }

    /** Media keys while the app is not running: Pause must not start it. */
    public static final class Receiver extends MediaButtonReceiver {
        @Override
        public void onReceive(Context context, Intent intent) {
            if (!PlayerWidgets.INSTANCE.running()) {
                KeyEvent key = keyOf(intent);
                if (key != null && key.getKeyCode() == KeyEvent.KEYCODE_MEDIA_PAUSE) return;
                // With the widgets' channel, which also installs the callback.
                PlayerWidgets.INSTANCE.wake(context);
            }
            super.onReceive(context, intent);
        }
    }
}
