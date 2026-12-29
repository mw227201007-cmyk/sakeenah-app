package com.sakeenah.sakeenah_app

import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val channelName = "com.sakeenah.sakeenah_app/native"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName).setMethodCallHandler { call, result ->
            when (call.method) {
                "requestOverlayPermission" -> {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M && !Settings.canDrawOverlays(this)) {
                        val intent = Intent(
                            Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
                            Uri.parse("package:$packageName")
                        )
                        startActivity(intent)
                        result.success(false)
                    } else {
                        result.success(true)
                    }
                }
                "startFloatingClock" -> {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M && !Settings.canDrawOverlays(this)) {
                        result.success(false)
                        return@setMethodCallHandler
                    }
                    val intent = Intent(this, FloatingClockService::class.java).apply {
                        putExtra("city", call.argument<String>("city") ?: "القاهرة")
                        putExtra("nextPrayer", call.argument<String>("nextPrayer") ?: "الفجر")
                        putExtra("nextTime", call.argument<String>("nextTime") ?: "")
                    }
                    startService(intent)
                    result.success(true)
                }
                "stopFloatingClock" -> {
                    stopService(Intent(this, FloatingClockService::class.java))
                    result.success(true)
                }
                "updateWidgetData" -> {
                    val prefs = getSharedPreferences("sakeenah_widget", MODE_PRIVATE).edit()
                    prefs.putString("city", call.argument<String>("city") ?: "")
                    prefs.putString("nextPrayer", call.argument<String>("nextPrayer") ?: "")
                    prefs.putString("nextTime", call.argument<String>("nextTime") ?: "")
                    prefs.putString("hijri", call.argument<String>("hijri") ?: "")
                    prefs.apply()
                    result.success(true)
                }
                "playPreviewTone" -> {
                    try {
                        val uri = android.media.RingtoneManager.getDefaultUri(android.media.RingtoneManager.TYPE_NOTIFICATION)
                        val r = android.media.RingtoneManager.getRingtone(applicationContext, uri)
                        r?.play()
                        result.success(true)
                    } catch (e: Exception) {
                        result.success(false)
                    }
                }
                else -> result.notImplemented()
            }
        }
    }
}
