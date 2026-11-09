package com.testp1.test_p1

import android.content.Intent
import android.provider.Settings
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterFragmentActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // M1: opens the OS settings page where the health permission can be
        // revoked (Connected devices screen -> "System settings"). The
        // Health Connect rationale activity alias also lands here.
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "test_p1/system_settings",
        ).setMethodCallHandler { call, result ->
            if (call.method == "open") {
                startActivity(Intent(Settings.ACTION_SETTINGS))
                result.success(null)
            } else {
                result.notImplemented()
            }
        }
    }
}
