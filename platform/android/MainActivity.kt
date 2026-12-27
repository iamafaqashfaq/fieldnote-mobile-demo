package dev.fieldnote.demo.fieldnote

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val preferences = getSharedPreferences("fieldnote_demo", MODE_PRIVATE)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "dev.fieldnote.demo/storage")
            .setMethodCallHandler { call, result ->
                val key = call.argument<String>("key")
                if (key !in setOf("client-v1", "server-v1")) {
                    result.error("INVALID_KEY", "Unknown demo storage key", null)
                    return@setMethodCallHandler
                }
                when (call.method) {
                    "read" -> result.success(preferences.getString(key, null))
                    "write" -> {
                        val value = call.argument<String>("value")
                        if (value == null || !preferences.edit().putString(key, value).commit()) {
                            result.error("WRITE_FAILED", "Could not persist demo record", null)
                        } else {
                            result.success(null)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }
}
