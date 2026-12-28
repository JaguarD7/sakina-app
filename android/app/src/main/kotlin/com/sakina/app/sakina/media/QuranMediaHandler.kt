package com.sakina.app.sakina.media

import android.content.Context
import android.os.Handler
import android.os.Looper
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * MethodChannel bridge between Flutter QuranProvider and native lock-screen media service.
 */
class QuranMediaHandler(
    private val context: Context,
    channel: MethodChannel
) : MethodChannel.MethodCallHandler {
    companion object {
        const val CHANNEL = "com.sakina.app.sakina/quran_media"
        @Volatile
        private var activeChannel: MethodChannel? = null
        private val mainHandler = Handler(Looper.getMainLooper())

        fun dispatchAction(action: String) {
            val ch = activeChannel ?: return
            mainHandler.post {
                try {
                    ch.invokeMethod("onMediaAction", mapOf("action" to action))
                } catch (_: Exception) {}
            }
        }
    }

    init {
        activeChannel = channel
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "updatePlayback" -> {
                val title = call.argument<String>("title") ?: "القرآن الكريم"
                val subtitle = call.argument<String>("subtitle") ?: "سكينة"
                val isPlaying = call.argument<Boolean>("isPlaying") ?: false
                try {
                    QuranMediaService.update(context, title, subtitle, isPlaying)
                    result.success(true)
                } catch (e: Exception) {
                    result.error("MEDIA_ERR", e.message, null)
                }
            }
            "stop" -> {
                QuranMediaService.stop(context)
                result.success(true)
            }
            else -> result.notImplemented()
        }
    }
}
