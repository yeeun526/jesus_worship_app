package com.jesusworship.jesus_worship_calendar_app

import android.content.Context
import android.content.Intent
import android.media.AudioManager
import android.provider.MediaStore
import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : AudioServiceActivity() {
    // 다트 쪽 코드는 lib/function/phone_service.dart에 있다.
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "jesus_light/phone")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "openVideoCamera" -> try {
                        startActivity(Intent(MediaStore.INTENT_ACTION_VIDEO_CAMERA))
                        result.success(null)
                    } catch (error: Exception) {
                        result.error("camera", error.message, null)
                    }
                    "isInCall" -> result.success(isInCall())
                    else -> result.notImplemented()
                }
            }
    }

    private fun isInCall(): Boolean {
        val audio = getSystemService(Context.AUDIO_SERVICE) as AudioManager
        return audio.mode != AudioManager.MODE_NORMAL
    }
}
