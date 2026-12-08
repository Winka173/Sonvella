package studio.sonvella.sonvella

import android.content.Intent
import android.os.Bundle
import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.engine.FlutterEngine

class MainActivity : AudioServiceActivity() {
    private var storeContent: StoreContentBridge? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        val launchIntent = intent
        super.onCreate(savedInstanceState)
        if (savedInstanceState == null) deliverWidgetLink(launchIntent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        deliverWidgetLink(intent)
    }

    private fun deliverWidgetLink(intent: Intent) {
        LastMixWidgetProvider.acceptLaunch(intent, flutterEngine?.dartExecutor?.binaryMessenger)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        storeContent = StoreContentBridge(this, flutterEngine.dartExecutor.binaryMessenger)
        LastMixWidgetProvider.connect(applicationContext, flutterEngine.dartExecutor.binaryMessenger)
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        storeContent?.close()
        storeContent = null
        super.cleanUpFlutterEngine(flutterEngine)
    }
}
