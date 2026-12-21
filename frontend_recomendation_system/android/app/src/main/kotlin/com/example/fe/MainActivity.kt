package com.example.fe

import android.content.Context
import android.media.RingtoneManager
import android.os.Build
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import android.speech.tts.TextToSpeech
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.android.RenderMode
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.Locale

class MainActivity : FlutterActivity(), TextToSpeech.OnInitListener {
    companion object {
        private const val TIMER_CHANNEL = "bep_que/timer_alert"
        private const val TTS_CHANNEL = "bep_que/tts"
    }

    private var tts: TextToSpeech? = null
    private var ttsReady = false
    private var pendingSpeakText: String? = null

    // Dùng TextureView tránh mất surface (màn hình đen) khi quay về từ Camera hệ thống.
    override fun getRenderMode(): RenderMode = RenderMode.texture

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        tts = TextToSpeech(applicationContext, this)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, TIMER_CHANNEL)
            .setMethodCallHandler { call, result ->
                if (call.method == "triggerAlarm") {
                    triggerTimerAlarm()
                    result.success(null)
                } else {
                    result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, TTS_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "speak" -> {
                        val text = call.argument<String>("text")?.trim().orEmpty()
                        if (text.isNotEmpty()) {
                            speakVietnamese(text)
                        }
                        result.success(null)
                    }
                    "stop" -> {
                        pendingSpeakText = null
                        tts?.stop()
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    override fun onInit(status: Int) {
        if (status == TextToSpeech.SUCCESS) {
            val viLocale = Locale("vi", "VN")
            val langResult = tts?.setLanguage(viLocale)
            if (langResult == TextToSpeech.LANG_MISSING_DATA ||
                langResult == TextToSpeech.LANG_NOT_SUPPORTED
            ) {
                tts?.language = Locale.getDefault()
            }
            tts?.setSpeechRate(0.95f)
            ttsReady = true
            pendingSpeakText?.let { text ->
                pendingSpeakText = null
                tts?.speak(text, TextToSpeech.QUEUE_FLUSH, null, "bep_que_step")
            }
        }
    }

    private fun speakVietnamese(text: String) {
        if (!ttsReady) {
            pendingSpeakText = text
            return
        }
        tts?.speak(text, TextToSpeech.QUEUE_FLUSH, null, "bep_que_step")
    }

    private fun triggerTimerAlarm() {
        val pattern = longArrayOf(0, 350, 150, 350, 150, 500)
        try {
            val vibrator = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                val manager = getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as VibratorManager
                manager.defaultVibrator
            } else {
                @Suppress("DEPRECATION")
                getSystemService(Context.VIBRATOR_SERVICE) as Vibrator
            }
            if (vibrator.hasVibrator()) {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                    vibrator.vibrate(VibrationEffect.createWaveform(pattern, -1))
                } else {
                    @Suppress("DEPRECATION")
                    vibrator.vibrate(pattern, -1)
                }
            }
        } catch (_: Exception) {
        }

        try {
            val uri = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION)
            RingtoneManager.getRingtone(applicationContext, uri)?.play()
        } catch (_: Exception) {
        }
    }

    override fun onDestroy() {
        pendingSpeakText = null
        tts?.stop()
        tts?.shutdown()
        tts = null
        super.onDestroy()
    }
}
