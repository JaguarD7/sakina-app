package com.sakina.app.sakina.mosque

import android.Manifest
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.provider.Settings
import androidx.core.content.ContextCompat
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * Flutter MethodChannel bridge for automatic mosque detection & DND / ringer control.
 */
class MosqueSilentHandler(private val context: Context) : MethodChannel.MethodCallHandler {
    companion object {
        const val CHANNEL = "com.sakina.app.sakina/mosque_silent"
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "getStatus" -> {
                result.success(
                    mapOf(
                        "hasDndPermission" to MosqueSilentStore.hasDndPermission(context),
                        "isServiceRunning" to MosqueMonitorService.isRunning,
                        "isSilencedBySakina" to MosqueSilentStore.isSilencedBySakina(context),
                        "activeMosqueName" to MosqueSilentStore.getActiveMosqueName(context),
                        "ringerMode" to MosqueSilentStore.getCurrentRingerMode(context)
                    )
                )
            }
            "openDndSettings" -> {
                try {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                        val intent = Intent(Settings.ACTION_NOTIFICATION_POLICY_ACCESS_SETTINGS).apply {
                            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        }
                        context.startActivity(intent)
                    }
                    result.success(true)
                } catch (e: Exception) {
                    result.error("DND_SETTINGS_ERR", e.message, null)
                }
            }
            "openAppSettings" -> {
                try {
                    val intent = Intent(
                        Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                        Uri.parse("package:${context.packageName}")
                    ).apply {
                        addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                    }
                    context.startActivity(intent)
                    result.success(true)
                } catch (e: Exception) {
                    result.error("APP_SETTINGS_ERR", e.message, null)
                }
            }
            "syncConfig" -> {
                val enabled = call.argument<Boolean>("enabled") ?: false
                val radius = call.argument<Int>("radiusMeters") ?: MosqueSilentStore.DEFAULT_RADIUS
                val actionMode = call.argument<String>("actionMode") ?: "silent"
                val mosquesJson = call.argument<String>("mosquesJson")

                MosqueSilentStore.setEnabled(context, enabled)
                MosqueSilentStore.setRadiusMeters(context, radius)
                MosqueSilentStore.setActionMode(context, actionMode)
                if (!mosquesJson.isNullOrBlank()) {
                    MosqueSilentStore.saveMosquesJson(context, mosquesJson)
                }

                val hasLoc = ContextCompat.checkSelfPermission(
                    context, Manifest.permission.ACCESS_FINE_LOCATION
                ) == PackageManager.PERMISSION_GRANTED ||
                    ContextCompat.checkSelfPermission(
                        context, Manifest.permission.ACCESS_COARSE_LOCATION
                    ) == PackageManager.PERMISSION_GRANTED

                try {
                    if (enabled && hasLoc) {
                        MosqueMonitorService.start(context)
                    } else if (!enabled) {
                        MosqueMonitorService.stop(context)
                    }
                    result.success(true)
                } catch (e: Exception) {
                    result.error("SERVICE_ERR", e.message, null)
                }
            }
            "enterSilentNow" -> {
                val mosqueName = call.argument<String>("mosqueName") ?: "المسجد"
                val actionMode = call.argument<String>("actionMode")
                    ?: MosqueSilentStore.getActionMode(context)
                val ok = MosqueSilentStore.enterSilentMode(context, mosqueName, actionMode)
                MosqueMonitorService.refreshNotification(context)
                result.success(ok)
            }
            "restoreSoundNow" -> {
                val ok = MosqueSilentStore.restorePreviousSoundMode(context)
                MosqueMonitorService.refreshNotification(context)
                result.success(ok)
            }
            "openExternalMap" -> {
                val lat = call.argument<Double>("lat") ?: 0.0
                val lng = call.argument<Double>("lng") ?: 0.0
                val label = call.argument<String>("label") ?: "مسجد"
                try {
                    val encoded = Uri.encode(label)
                    val geoUri = Uri.parse("geo:$lat,$lng?q=$lat,$lng($encoded)")
                    val mapIntent = Intent(Intent.ACTION_VIEW, geoUri).apply {
                        addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                    }
                    if (mapIntent.resolveActivity(context.packageManager) != null) {
                        context.startActivity(mapIntent)
                        result.success(true)
                    } else {
                        val webUri = Uri.parse("https://maps.google.com/?q=$lat,$lng")
                        val webIntent = Intent(Intent.ACTION_VIEW, webUri).apply {
                            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        }
                        context.startActivity(webIntent)
                        result.success(true)
                    }
                } catch (_: Exception) {
                    try {
                        val webUri = Uri.parse("https://maps.google.com/?q=$lat,$lng")
                        val webIntent = Intent(Intent.ACTION_VIEW, webUri).apply {
                            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        }
                        context.startActivity(webIntent)
                        result.success(true)
                    } catch (e: Exception) {
                        result.error("OPEN_MAP_ERR", e.message, null)
                    }
                }
            }
            else -> result.notImplemented()
        }
    }
}
