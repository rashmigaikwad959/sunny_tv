package com.sunnytv.sunny_tv

import android.content.Context
import android.media.AudioManager
import android.media.MediaPlayer
import android.os.Bundle
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var chime: MediaPlayer? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // Stop the TV screensaver from kicking in while a channel is playing.
        window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "sunny_tv/native")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "playChime" -> { playChime(); result.success(null) }
                    "stopChime" -> { stopChime(); result.success(null) }
                    // True while some audio track is really playing. A stream whose audio is
                    // missing or undecodable never opens an audio track, so this stays false.
                    "audioActive" -> {
                        val am = getSystemService(Context.AUDIO_SERVICE) as AudioManager
                        result.success(am.isMusicActive)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun playChime() {
        try {
            stopChime()
            val p = MediaPlayer.create(this, R.raw.sunny_chime) ?: return
            p.setVolume(1f, 1f)
            p.setOnCompletionListener { mp ->
                mp.release()
                if (chime === mp) chime = null
            }
            chime = p
            p.start()
        } catch (e: Exception) {
        }
    }

    private fun stopChime() {
        try {
            chime?.release()
        } catch (e: Exception) {
        }
        chime = null
    }

    override fun onDestroy() {
        stopChime()
        super.onDestroy()
    }
}
