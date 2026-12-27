package com.sakina.app.sakina.updater

import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import androidx.core.content.FileProvider
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.BufferedInputStream
import java.io.File
import java.io.FileOutputStream
import java.net.HttpURLConnection
import java.net.URL
import java.util.concurrent.Executors

/**
 * Native Android in-app APK updater:
 * Downloads the latest APK over HTTPS with live progress callbacks, then launches
 * Android's Package Installer via FileProvider so the user updates in-place with 1 tap.
 */
class AppUpdaterHandler(private val context: Context) :
    MethodChannel.MethodCallHandler, EventChannel.StreamHandler {

    companion object {
        const val METHOD_CHANNEL = "com.sakina.app.sakina/updater"
        const val PROGRESS_CHANNEL = "com.sakina.app.sakina/updater_progress"
    }

    private val mainHandler = Handler(Looper.getMainLooper())
    private val executor = Executors.newSingleThreadExecutor()
    private var progressSink: EventChannel.EventSink? = null

    override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
        progressSink = events
    }

    override fun onCancel(arguments: Any?) {
        progressSink = null
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "getSupportedAbi" -> {
                val abi = if (Build.SUPPORTED_ABIS.contains("arm64-v8a")) {
                    "arm64-v8a"
                } else {
                    "armeabi-v7a"
                }
                result.success(abi)
            }
            "canRequestPackageInstalls" -> {
                val allowed = Build.VERSION.SDK_INT < Build.VERSION_CODES.O ||
                    context.packageManager.canRequestPackageInstalls()
                result.success(allowed)
            }
            "openInstallPermissionSettings" -> {
                try {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                        val intent = Intent(
                            Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
                            Uri.parse("package:${context.packageName}")
                        ).apply {
                            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        }
                        context.startActivity(intent)
                    }
                    result.success(true)
                } catch (e: Exception) {
                    result.error("SETTINGS_ERR", e.message, null)
                }
            }
            "downloadAndInstall" -> {
                val url = call.argument<String>("url")
                if (url.isNullOrBlank()) {
                    result.error("BAD_URL", "Download URL is empty", null)
                    return
                }
                downloadAndInstall(url, result)
            }
            else -> result.notImplemented()
        }
    }

    private fun downloadAndInstall(urlStr: String, result: MethodChannel.Result) {
        executor.execute {
            try {
                val updatesDir = File(context.cacheDir, "updates").apply { mkdirs() }
                val apkFile = File(updatesDir, "sakina-update.apk")
                if (apkFile.exists()) apkFile.delete()

                val connection = (URL(urlStr).openConnection() as HttpURLConnection).apply {
                    connectTimeout = 15_000
                    readTimeout = 30_000
                    instanceFollowRedirects = true
                    connect()
                }

                if (connection.responseCode !in 200..299) {
                    val code = connection.responseCode
                    connection.disconnect()
                    mainHandler.post {
                        result.error("HTTP_ERR", "Server returned HTTP $code", null)
                    }
                    return@execute
                }

                val totalBytes = connection.contentLengthLong.coerceAtLeast(1L)
                var downloadedBytes = 0L
                var lastPct = -1

                BufferedInputStream(connection.inputStream).use { input ->
                    FileOutputStream(apkFile).use { output ->
                        val buffer = ByteArray(16 * 1024)
                        var count: Int
                        while (input.read(buffer).also { count = it } != -1) {
                            output.write(buffer, 0, count)
                            downloadedBytes += count
                            val pct = ((downloadedBytes * 100L) / totalBytes).toInt().coerceIn(0, 100)
                            if (pct != lastPct) {
                                lastPct = pct
                                mainHandler.post { progressSink?.success(pct) }
                            }
                        }
                        output.flush()
                    }
                }
                connection.disconnect()

                mainHandler.post {
                    try {
                        val apkUri = FileProvider.getUriForFile(
                            context,
                            "${context.packageName}.fileprovider",
                            apkFile
                        )
                        val installIntent = Intent(Intent.ACTION_VIEW).apply {
                            setDataAndType(apkUri, "application/vnd.android.package-archive")
                            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        }
                        context.startActivity(installIntent)
                        result.success(true)
                    } catch (e: Exception) {
                        result.error("INSTALL_ERR", e.message, null)
                    }
                }
            } catch (e: Exception) {
                mainHandler.post {
                    result.error("DOWNLOAD_ERR", e.message, null)
                }
            }
        }
    }
}
