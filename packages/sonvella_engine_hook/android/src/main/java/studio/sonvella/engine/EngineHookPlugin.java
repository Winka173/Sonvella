package studio.sonvella.engine;

import android.content.Context;
import androidx.annotation.NonNull;
import io.flutter.embedding.engine.plugins.FlutterPlugin;

/**
 * Hands every Flutter engine to the application while it is being built, so
 * before any Dart code runs. The engine often starts without a window: System
 * UI or Bluetooth binds the audio service (after a restart of the phone, for
 * example), or a widget or media key is pressed. Channels that were registered
 * by the activity came too late for `main()` then, for the life of the process.
 *
 * A plugin, because only plugins are registered by the engine itself.
 */
public final class EngineHookPlugin implements FlutterPlugin {
    /** Implemented by the application class. Called on the main thread. */
    public interface Host {
        void onEngineAttached(@NonNull FlutterPluginBinding binding);

        void onEngineDetached(@NonNull FlutterPluginBinding binding);
    }

    @Override
    public void onAttachedToEngine(@NonNull FlutterPluginBinding binding) {
        host(binding.getApplicationContext()).onEngineAttached(binding);
    }

    @Override
    public void onDetachedFromEngine(@NonNull FlutterPluginBinding binding) {
        host(binding.getApplicationContext()).onEngineDetached(binding);
    }

    private static Host host(Context context) {
        return (Host) context.getApplicationContext();
    }
}
