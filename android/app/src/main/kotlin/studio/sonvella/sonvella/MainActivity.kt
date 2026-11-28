package studio.sonvella.sonvella

import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.engine.FlutterEngine

class MainActivity : AudioServiceActivity() {
    private var storeContent: StoreContentBridge? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        storeContent = StoreContentBridge(this, flutterEngine.dartExecutor.binaryMessenger)
        // Not removed in cleanUpFlutterEngine: the engine outlives the activity
        // while sound plays, and the widgets keep following it.
        PlayerWidgets.install(this, flutterEngine.dartExecutor.binaryMessenger)
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        storeContent?.close()
        storeContent = null
        super.cleanUpFlutterEngine(flutterEngine)
    }
}
