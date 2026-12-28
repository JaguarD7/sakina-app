package com.sakina.app.sakina.mosque

import android.annotation.SuppressLint
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.Settings
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * Flutter MethodChannel bridge for automatic mosque detection, DND / ringer control,
 * battery optimization exemption, and instant geofence re-checking.
 */
class MosqueSilentHandler(private val context: Context) : MethodChannel.MethodCallHandler {
    companion object {
        const val CHANNEL = "com.sakina.app.sakina/mosque_silent"
    }

    @SuppressLint("BatteryLife")
    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "getStatus" -> {
                val acc = MosqueSilentStore.getLastCheckAccuracy(context)
                val dist = MosqueSilentStore.getNearestMosqueDist(context)
                result.success(
                    mapOf(
                        "hasDndPermission" to MosqueSilentStore.hasDndPermission(context),
                        "hasNotificationPermission" to MosqueSilentStore.hasNotificationPermission(context),
                        "isIgnoringBatteryOptimizations" to MosqueSilentStore.isIgnoringBatteryOptimizations(context),
                        "isServiceRunning" to MosqueMonitorService.isRunning,
                        "isSilencedBySakina" to MosqueSilentStore.isSilencedBySakina(context),
                        "activeMosqueName" to MosqueSilentStore.getActiveMosqueName(context),
                        "ringerMode" to MosqueSilentStore.getCurrentRingerMode(context),
                        "lastCheckAccuracy" to (if (acc >= 0f) acc.toDouble() else null),
                        "lastCheckMs" to MosqueSilentStore.getLastCheckMs(context),
                        "nearestMosqueName" to MosqueSilentStore.getNearestMosqueName(context),
                        "nearestDistanceMeters" to dist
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
            "openNotificationSettings" -> {
                try {
                    val intent = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                        Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS).apply {
                            putExtra(Settings.EXTRA_APP_PACKAGE, context.packageName)
                            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        }
                    } else {
                        Intent(
                            Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                            Uri.parse("package:${context.packageName}")
                        ).apply {
                            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        }
                    }
                    context.startActivity(intent)
                    result.success(true)
                } catch (e: Exception) {
                    result.error("NOTIF_SETTINGS_ERR", e.message, null)
                }
            }
            "requestIgnoreBatteryOptimizations" -> {
                try {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                        val intent = Intent(
                            Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS,
                            Uri.parse("package:${context.packageName}")
                        ).apply {
                            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        }
                        context.startActivity(intent)
                    }
                    result.success(true)
                } catch (_: Exception) {
                    try {
                        val fallback = Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS).apply {
                            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        }
                        context.startActivity(fallback)
                        result.success(true)
                    } catch (e: Exception) {
                        result.error("BATTERY_SETTINGS_ERR", e.message, null)
                    }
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

                try {
                    if (enabled && MosqueSilentStore.hasLocationPermission(context)) {
                        // Force an immediate fresh GPS check so users ALREADY inside a mosque get silenced right away.
                        MosqueMonitorService.checkNow(context)
                    } else if (!enabled) {
                        MosqueMonitorService.stopAndRestore(context)
                    }
                    result.success(true)
                } catch (e: Exception) {
                    result.error("SERVICE_ERR", e.message, null)
                }
            }
            "checkNow" -> {
                try {
                    if (MosqueSilentStore.isEnabled(context) &&
                        MosqueSilentStore.hasLocationPermission(context)
                    ) {
                        MosqueMonitorService.checkNow(context)
                        result.success(true)
                    } else {
                        result.success(false)
                    }
                } catch (e: Exception) {
                    result.error("CHECK_ERR", e.message, null)
                }
            }
            "enterSilentNow" -> {
                val mosqueName = call.argument<String>("mosqueName") ?: "المسجد"
                val actionMode = call.argument<String>("actionMode")
                    ?: MosqueSilentStore.getActionMode(context)
                val ok = MosqueSilentStore.enterSilentMode(
                    context = context,
                    mosqueName = mosqueName,
                    mode = actionMode,
                    mosqueId = "manual_test",
                    notify = true
                )
                MosqueMonitorService.refreshNotification(context)
                result.success(ok)
            }
            "restoreSoundNow" -> {
                val ok = MosqueSilentStore.restorePreviousSoundMode(
                    context = context,
                    isManualOverride = true,
                    notify = false
                )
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
