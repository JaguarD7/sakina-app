package com.sakina.app.sakina

import android.os.Bundle
import com.sakina.app.sakina.compass.CompassSensorHandler
import com.sakina.app.sakina.media.QuranMediaHandler
import com.sakina.app.sakina.mosque.MosqueMonitorService
import com.sakina.app.sakina.mosque.MosqueSilentHandler
import com.sakina.app.sakina.mosque.MosqueSilentStore
import com.sakina.app.sakina.updater.AppUpdaterHandler
import com.sakina.app.sakina.widgets.LockScreenPrayerHelper
import com.sakina.app.sakina.widgets.WidgetRefreshWorker
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        WidgetRefreshWorker.schedule(applicationContext)
    }

    override fun onResume() {
        super.onResume()
        if (MosqueSilentStore.isEnabled(applicationContext) &&
            MosqueSilentStore.hasLocationPermission(applicationContext)
        ) {
            try {
                MosqueMonitorService.checkNow(applicationContext)
            } catch (_: Exception) {}
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger

        // Precision True-North sensor-fused Qibla compass
        EventChannel(messenger, CompassSensorHandler.CHANNEL)
            .setStreamHandler(CompassSensorHandler(applicationContext))

        // Native in-app APK auto-updater
        val updater = AppUpdaterHandler(applicationContext)
        MethodChannel(messenger, AppUpdaterHandler.METHOD_CHANNEL)
            .setMethodCallHandler(updater)
        EventChannel(messenger, AppUpdaterHandler.PROGRESS_CHANNEL)
            .setStreamHandler(updater)

        // Automatic mosque detection & DND / silent mode controller
        MethodChannel(messenger, MosqueSilentHandler.CHANNEL)
            .setMethodCallHandler(MosqueSilentHandler(applicationContext))

        // Background Quran lock-screen media controller
        val mediaChannel = MethodChannel(messenger, QuranMediaHandler.CHANNEL)
        mediaChannel.setMethodCallHandler(QuranMediaHandler(applicationContext, mediaChannel))

        // Live Lock-Screen Prayer Countdown Bar controller
        MethodChannel(messenger, "com.sakina.app.sakina/lockscreen_widget")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "refresh" -> {
                        LockScreenPrayerHelper.refresh(applicationContext)
                        result.success(true)
                    }
                    "cancel" -> {
                        LockScreenPrayerHelper.cancel(applicationContext)
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            }
    }
}
