package com.sakeenah.sakeenah_app

import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.provider.Settings
import android.speech.tts.TextToSpeech
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.Locale

class MainActivity : FlutterActivity(), TextToSpeech.OnInitListener {
    private val channelName = "com.sakeenah.sakeenah_app/native"
    private var tts: TextToSpeech? = null
    private var ttsReady = false
    private var pendingAudioResult: MethodChannel.Result? = null
    private val reqPickAudio = 4012

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        tts = TextToSpeech(this, this)
    }

    override fun onInit(status: Int) {
        if (status == TextToSpeech.SUCCESS) {
            val res = tts?.setLanguage(Locale("ar"))
            ttsReady = res != TextToSpeech.LANG_MISSING_DATA && res != TextToSpeech.LANG_NOT_SUPPORTED
        }
    }

    override fun onDestroy() {
        tts?.stop()
        tts?.shutdown()
        super.onDestroy()
    }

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
                "speakArabic" -> {
                    val text = call.argument<String>("text") ?: ""
                    if (ttsReady && text.isNotEmpty()) {
                        tts?.speak(text, TextToSpeech.QUEUE_FLUSH, null, "sakeenah_tts")
                        result.success(true)
                    } else {
                        result.success(false)
                    }
                }
                "stopSpeaking" -> {
                    tts?.stop()
                    result.success(true)
                }
                "pickAudioFile" -> {
                    pendingAudioResult = result
                    val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                        addCategory(Intent.CATEGORY_OPENABLE)
                        type = "audio/*"
                    }
                    startActivityForResult(intent, reqPickAudio)
                }
                else -> result.notImplemented()
            }
        }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == reqPickAudio) {
            val res = pendingAudioResult
            pendingAudioResult = null
            if (resultCode == RESULT_OK && data?.data != null) {
                val uri = data.data!!
                try {
                    contentResolver.takePersistableUriPermission(uri, Intent.FLAG_GRANT_READ_URI_PERMISSION)
                } catch (_: Exception) {}
                res?.success(uri.toString())
            } else {
                res?.success(null)
            }
        }
    }
}
