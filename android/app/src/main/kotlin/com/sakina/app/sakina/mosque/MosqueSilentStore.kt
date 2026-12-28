package com.sakina.app.sakina.mosque

import android.Manifest
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.media.AudioManager
import android.os.Build
import android.os.PowerManager
import androidx.core.app.NotificationCompat
import androidx.core.content.ContextCompat
import com.sakina.app.sakina.MainActivity
import com.sakina.app.sakina.R
import org.json.JSONArray
import org.json.JSONObject
import kotlin.math.asin
import kotlin.math.cos
import kotlin.math.pow
import kotlin.math.sin
import kotlin.math.sqrt

data class NativeMosque(
    val id: String,
    val nameAr: String,
    val nameEn: String,
    val lat: Double,
    val lng: Double,
    val isCustom: Boolean = false,
    val customRadiusMeters: Double? = null,
    val polygon: List<Pair<Double, Double>> = emptyList(),
    val source: String = "osm",
    val address: String? = null
) {
    val hasPolygon: Boolean get() = polygon.size >= 3

    fun effectiveRadius(globalRadius: Double): Double =
        customRadiusMeters ?: globalRadius
}

/**
 * Shared state, bulletproof DND / ringer controller, and polished Arabic alerts
 * for Sakina's automatic mosque silencing (circles + user-drawn polygons).
 */
object MosqueSilentStore {
    private const val PREFS_NAME = "sakina_mosque_prefs"

    private const val KEY_ENABLED = "enabled"
    private const val KEY_RADIUS = "radius_meters"
    private const val KEY_ACTION = "action_mode"
    private const val KEY_SILENCED = "is_silenced_by_sakina"
    private const val KEY_ACTIVE_MOSQUE = "active_mosque_name"
    private const val KEY_ACTIVE_MOSQUE_ID = "active_mosque_id"
    private const val KEY_MANUAL_OVERRIDE_ID = "manual_override_mosque_id"
    private const val KEY_PREV_RINGER = "prev_ringer_mode"
    private const val KEY_PREV_FILTER = "prev_interruption_filter"
    private const val KEY_PREV_RING_VOL = "prev_ring_volume"
    private const val KEY_PREV_NOTIF_VOL = "prev_notif_volume"
    private const val KEY_OUTSIDE_STREAK = "outside_streak"
    private const val KEY_MOSQUES_JSON = "mosques_json"
    private const val KEY_LAST_FETCH_LAT = "last_fetch_lat"
    private const val KEY_LAST_FETCH_LNG = "last_fetch_lng"
    private const val KEY_LAST_FETCH_MS = "last_fetch_ms"
    private const val KEY_LAST_CHECK_LAT = "last_check_lat"
    private const val KEY_LAST_CHECK_LNG = "last_check_lng"
    private const val KEY_LAST_CHECK_ACC = "last_check_acc"
    private const val KEY_LAST_CHECK_MS = "last_check_ms"
    private const val KEY_NEAREST_NAME = "nearest_mosque_name"
    private const val KEY_NEAREST_DIST = "nearest_mosque_dist"

    const val ENTER_ALERT_CHANNEL_ID = "sakina_mosque_enter_alerts"
    const val EXIT_ALERT_CHANNEL_ID = "sakina_mosque_exit_alerts"
    const val ENTER_ALERT_NOTIFICATION_ID = 4108
    const val EXIT_ALERT_NOTIFICATION_ID = 4109

    const val DEFAULT_RADIUS = 45
    const val EXIT_HYSTERESIS_METERS = 35
    const val POLYGON_EDGE_BUFFER_METERS = 12.0
    const val CIRCLE_INDOOR_BUFFER_METERS = 10.0

    private fun prefs(context: Context) =
        context.applicationContext.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)

    fun isEnabled(context: Context): Boolean = prefs(context).getBoolean(KEY_ENABLED, false)

    fun setEnabled(context: Context, enabled: Boolean) {
        prefs(context).edit().putBoolean(KEY_ENABLED, enabled).commit()
    }

    fun getRadiusMeters(context: Context): Int =
        prefs(context).getInt(KEY_RADIUS, DEFAULT_RADIUS).coerceIn(25, 150)

    fun setRadiusMeters(context: Context, radius: Int) {
        prefs(context).edit().putInt(KEY_RADIUS, radius.coerceIn(25, 150)).apply()
    }

    fun getActionMode(context: Context): String =
        prefs(context).getString(KEY_ACTION, "silent") ?: "silent"

    fun setActionMode(context: Context, mode: String) {
        val safe = if (mode == "vibrate") "vibrate" else "silent"
        prefs(context).edit().putString(KEY_ACTION, safe).apply()
    }

    fun isSilencedBySakina(context: Context): Boolean =
        prefs(context).getBoolean(KEY_SILENCED, false)

    fun getActiveMosqueName(context: Context): String? =
        prefs(context).getString(KEY_ACTIVE_MOSQUE, null)

    fun getActiveMosqueId(context: Context): String? =
        prefs(context).getString(KEY_ACTIVE_MOSQUE_ID, null)

    fun getManualOverrideMosqueId(context: Context): String? =
        prefs(context).getString(KEY_MANUAL_OVERRIDE_ID, null)

    fun clearManualOverride(context: Context) {
        prefs(context).edit().remove(KEY_MANUAL_OVERRIDE_ID).apply()
    }

    fun getOutsideStreak(context: Context): Int =
        prefs(context).getInt(KEY_OUTSIDE_STREAK, 0)

    fun setOutsideStreak(context: Context, streak: Int) {
        prefs(context).edit().putInt(KEY_OUTSIDE_STREAK, streak.coerceAtLeast(0)).apply()
    }

    fun recordLocationCheck(
        context: Context,
        lat: Double,
        lng: Double,
        accuracyMeters: Float,
        nearestName: String?,
        nearestDistMeters: Double?
    ) {
        prefs(context).edit()
            .putLong(KEY_LAST_CHECK_LAT, lat.toBits())
            .putLong(KEY_LAST_CHECK_LNG, lng.toBits())
            .putFloat(KEY_LAST_CHECK_ACC, accuracyMeters)
            .putLong(KEY_LAST_CHECK_MS, System.currentTimeMillis())
            .apply {
                if (nearestName != null) putString(KEY_NEAREST_NAME, nearestName) else remove(KEY_NEAREST_NAME)
                if (nearestDistMeters != null && nearestDistMeters.isFinite()) {
                    putLong(KEY_NEAREST_DIST, nearestDistMeters.toBits())
                } else {
                    remove(KEY_NEAREST_DIST)
                }
            }
            .apply()
    }

    fun getLastCheckMs(context: Context): Long = prefs(context).getLong(KEY_LAST_CHECK_MS, 0L)

    fun getLastCheckAccuracy(context: Context): Float =
        prefs(context).getFloat(KEY_LAST_CHECK_ACC, -1f)

    fun getLastCheckLat(context: Context): Double =
        Double.fromBits(prefs(context).getLong(KEY_LAST_CHECK_LAT, 0.0.toBits()))

    fun getLastCheckLng(context: Context): Double =
        Double.fromBits(prefs(context).getLong(KEY_LAST_CHECK_LNG, 0.0.toBits()))

    fun getNearestMosqueName(context: Context): String? =
        prefs(context).getString(KEY_NEAREST_NAME, null)

    fun getNearestMosqueDist(context: Context): Double? {
        val p = prefs(context)
        return if (p.contains(KEY_NEAREST_DIST)) {
            Double.fromBits(p.getLong(KEY_NEAREST_DIST, 0.0.toBits()))
        } else {
            null
        }
    }

    fun getMosques(context: Context): List<NativeMosque> {
        val raw = prefs(context).getString(KEY_MOSQUES_JSON, null) ?: return emptyList()
        return try {
            val arr = JSONArray(raw)
            val list = ArrayList<NativeMosque>(arr.length())
            for (i in 0 until arr.length()) {
                val o = arr.optJSONObject(i) ?: continue
                val polyArr = o.optJSONArray("polygon")
                val polygon = if (polyArr != null) {
                    val pts = ArrayList<Pair<Double, Double>>(polyArr.length())
                    for (j in 0 until polyArr.length()) {
                        val pt = polyArr.optJSONObject(j) ?: continue
                        val pLat = pt.optDouble("lat", pt.optDouble("latitude", Double.NaN))
                        val pLng = pt.optDouble("lng", pt.optDouble("longitude", Double.NaN))
                        if (!pLat.isNaN() && !pLng.isNaN()) {
                            pts.add(Pair(pLat, pLng))
                        }
                    }
                    pts
                } else {
                    emptyList()
                }

                val customRadius = if (o.has("customRadiusMeters") && !o.isNull("customRadiusMeters")) {
                    o.optDouble("customRadiusMeters").takeIf { !it.isNaN() && it > 0.0 }
                } else {
                    null
                }

                list.add(
                    NativeMosque(
                        id = o.optString("id"),
                        nameAr = o.optString("nameAr", "مسجد قريب"),
                        nameEn = o.optString("nameEn", "Nearby Mosque"),
                        lat = o.optDouble("latitude", o.optDouble("lat", 0.0)),
                        lng = o.optDouble("longitude", o.optDouble("lng", 0.0)),
                        isCustom = o.optBoolean("isCustom", false),
                        customRadiusMeters = customRadius,
                        polygon = polygon,
                        source = o.optString("source", if (o.optBoolean("isCustom", false)) "custom" else "osm"),
                        address = o.optString("address", "").takeIf { it.isNotBlank() }
                    )
                )
            }
            list
        } catch (_: Exception) {
            emptyList()
        }
    }

    fun saveMosques(context: Context, mosques: List<NativeMosque>) {
        val arr = JSONArray()
        for (m in mosques) {
            arr.put(
                JSONObject().apply {
                    put("id", m.id)
                    put("nameAr", m.nameAr)
                    put("nameEn", m.nameEn)
                    put("latitude", m.lat)
                    put("longitude", m.lng)
                    put("isCustom", m.isCustom)
                    put("source", m.source)
                    if (m.customRadiusMeters != null) {
                        put("customRadiusMeters", m.customRadiusMeters)
                    }
                    if (!m.address.isNullOrBlank()) {
                        put("address", m.address)
                    }
                    if (m.polygon.isNotEmpty()) {
                        val polyArr = JSONArray()
                        for (pt in m.polygon) {
                            polyArr.put(
                                JSONObject().apply {
                                    put("lat", pt.first)
                                    put("lng", pt.second)
                                }
                            )
                        }
                        put("polygon", polyArr)
                    }
                }
            )
        }
        prefs(context).edit().putString(KEY_MOSQUES_JSON, arr.toString()).commit()
    }

    fun saveMosquesJson(context: Context, json: String) {
        prefs(context).edit().putString(KEY_MOSQUES_JSON, json).commit()
    }

    fun getLastFetchMs(context: Context): Long = prefs(context).getLong(KEY_LAST_FETCH_MS, 0L)

    fun getLastFetchLat(context: Context): Double =
        Double.fromBits(prefs(context).getLong(KEY_LAST_FETCH_LAT, 0.0.toBits()))

    fun getLastFetchLng(context: Context): Double =
        Double.fromBits(prefs(context).getLong(KEY_LAST_FETCH_LNG, 0.0.toBits()))

    fun markFetched(context: Context, lat: Double, lng: Double) {
        prefs(context).edit()
            .putLong(KEY_LAST_FETCH_MS, System.currentTimeMillis())
            .putLong(KEY_LAST_FETCH_LAT, lat.toBits())
            .putLong(KEY_LAST_FETCH_LNG, lng.toBits())
            .apply()
    }

    fun hasLocationPermission(context: Context): Boolean {
        val fine = ContextCompat.checkSelfPermission(
            context, Manifest.permission.ACCESS_FINE_LOCATION
        ) == PackageManager.PERMISSION_GRANTED
        val coarse = ContextCompat.checkSelfPermission(
            context, Manifest.permission.ACCESS_COARSE_LOCATION
        ) == PackageManager.PERMISSION_GRANTED
        return fine || coarse
    }

    fun hasDndPermission(context: Context): Boolean {
        val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        return nm.isNotificationPolicyAccessGranted
    }

    fun hasNotificationPermission(context: Context): Boolean {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            ContextCompat.checkSelfPermission(
                context, Manifest.permission.POST_NOTIFICATIONS
            ) == PackageManager.PERMISSION_GRANTED
        } else {
            true
        }
    }

    fun isIgnoringBatteryOptimizations(context: Context): Boolean {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            val pm = context.getSystemService(Context.POWER_SERVICE) as PowerManager
            pm.isIgnoringBatteryOptimizations(context.packageName)
        } else {
            true
        }
    }

    fun getCurrentRingerMode(context: Context): Int {
        val am = context.getSystemService(Context.AUDIO_SERVICE) as AudioManager
        return am.ringerMode
    }

    /**
     * Checks the ACTUAL system audio/DND state (not just cached SharedPreferences)
     * so we reliably re-enforce silence if the phone reverted to Normal mid-prayer.
     */
    fun isEffectivelySilenced(context: Context, mode: String): Boolean {
        val am = context.getSystemService(Context.AUDIO_SERVICE) as AudioManager
        val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        return if (mode == "vibrate") {
            am.ringerMode == AudioManager.RINGER_MODE_VIBRATE
        } else {
            val ringerMuted = am.ringerMode == AudioManager.RINGER_MODE_SILENT
            val dndActive = nm.currentInterruptionFilter != NotificationManager.INTERRUPTION_FILTER_ALL
            val ringZero = try {
                am.getStreamVolume(AudioManager.STREAM_RING) == 0
            } catch (_: Exception) {
                true
            }
            (ringerMuted || dndActive) && ringZero
        }
    }

    /**
     * Switches phone to Silent (DND Alarms Only + RINGER_MODE_SILENT + ring/notif volume 0 fallback)
     * or Vibrate, saving the exact previous state synchronously on initial transition,
     * and fires a crisp silent visual alert notification.
     */
    fun enterSilentMode(
        context: Context,
        mosqueName: String,
        mode: String,
        mosqueId: String? = null,
        notify: Boolean = true
    ): Boolean {
        if (!hasDndPermission(context)) return false
        val am = context.getSystemService(Context.AUDIO_SERVICE) as AudioManager
        val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        val p = prefs(context)

        val wasSilenced = p.getBoolean(KEY_SILENCED, false)
        if (!wasSilenced) {
            val prevRingVol = try {
                am.getStreamVolume(AudioManager.STREAM_RING)
            } catch (_: Exception) { -1 }
            val prevNotifVol = try {
                am.getStreamVolume(AudioManager.STREAM_NOTIFICATION)
            } catch (_: Exception) { -1 }
            p.edit()
                .putInt(KEY_PREV_RINGER, am.ringerMode)
                .putInt(KEY_PREV_FILTER, nm.currentInterruptionFilter)
                .putInt(KEY_PREV_RING_VOL, prevRingVol)
                .putInt(KEY_PREV_NOTIF_VOL, prevNotifVol)
                .commit()
        }

        return try {
            if (mode == "vibrate") {
                if (nm.currentInterruptionFilter != NotificationManager.INTERRUPTION_FILTER_ALL) {
                    nm.setInterruptionFilter(NotificationManager.INTERRUPTION_FILTER_ALL)
                }
                am.ringerMode = AudioManager.RINGER_MODE_VIBRATE
            } else {
                // Set DND (Alarms Only) FIRST so Samsung/Xiaomi/Pixel honor RINGER_MODE_SILENT reliably.
                nm.setInterruptionFilter(NotificationManager.INTERRUPTION_FILTER_ALARMS)
                try {
                    am.ringerMode = AudioManager.RINGER_MODE_SILENT
                } catch (_: Exception) {}
                // Extra OEM safety net: ensure ring & notification streams are muted to 0.
                try {
                    if (am.getStreamVolume(AudioManager.STREAM_RING) > 0) {
                        am.setStreamVolume(AudioManager.STREAM_RING, 0, 0)
                    }
                } catch (_: Exception) {}
                try {
                    if (am.getStreamVolume(AudioManager.STREAM_NOTIFICATION) > 0) {
                        am.setStreamVolume(AudioManager.STREAM_NOTIFICATION, 0, 0)
                    }
                } catch (_: Exception) {}
            }

            p.edit()
                .putBoolean(KEY_SILENCED, true)
                .putString(KEY_ACTIVE_MOSQUE, mosqueName)
                .apply {
                    if (!mosqueId.isNullOrBlank()) {
                        putString(KEY_ACTIVE_MOSQUE_ID, mosqueId)
                    }
                }
                .putInt(KEY_OUTSIDE_STREAK, 0)
                .remove(KEY_MANUAL_OVERRIDE_ID)
                .commit()

            if (notify) {
                showEnteredSilentAlert(context, mosqueName, mode)
            }
            true
        } catch (_: SecurityException) {
            false
        }
    }

    /**
     * Restores the exact ringer, DND filter, and stream volumes saved before Sakina silenced the phone.
     * When triggered manually by the user inside a mosque, remembers the override for that mosque
     * until they leave the mosque zone so it doesn't fight their manual action.
     */
    fun restorePreviousSoundMode(
        context: Context,
        isManualOverride: Boolean = false,
        notify: Boolean = true
    ): Boolean {
        val p = prefs(context)
        if (!p.getBoolean(KEY_SILENCED, false)) return false

        val prevMosqueName = p.getString(KEY_ACTIVE_MOSQUE, "المسجد") ?: "المسجد"
        val prevMosqueId = p.getString(KEY_ACTIVE_MOSQUE_ID, null)

        if (!hasDndPermission(context)) {
            p.edit()
                .putBoolean(KEY_SILENCED, false)
                .remove(KEY_ACTIVE_MOSQUE)
                .remove(KEY_ACTIVE_MOSQUE_ID)
                .putInt(KEY_OUTSIDE_STREAK, 0)
                .commit()
            return false
        }

        val am = context.getSystemService(Context.AUDIO_SERVICE) as AudioManager
        val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        val prevRinger = p.getInt(KEY_PREV_RINGER, AudioManager.RINGER_MODE_NORMAL)
        val prevFilter = p.getInt(KEY_PREV_FILTER, NotificationManager.INTERRUPTION_FILTER_ALL)
        val prevRingVol = p.getInt(KEY_PREV_RING_VOL, -1)
        val prevNotifVol = p.getInt(KEY_PREV_NOTIF_VOL, -1)

        return try {
            nm.setInterruptionFilter(prevFilter)
            am.ringerMode = prevRinger
            if (prevRinger == AudioManager.RINGER_MODE_NORMAL) {
                try {
                    if (prevRingVol > 0 && am.getStreamVolume(AudioManager.STREAM_RING) == 0) {
                        am.setStreamVolume(AudioManager.STREAM_RING, prevRingVol, 0)
                    }
                } catch (_: Exception) {}
                try {
                    if (prevNotifVol > 0 && am.getStreamVolume(AudioManager.STREAM_NOTIFICATION) == 0) {
                        am.setStreamVolume(AudioManager.STREAM_NOTIFICATION, prevNotifVol, 0)
                    }
                } catch (_: Exception) {}
            }

            p.edit()
                .putBoolean(KEY_SILENCED, false)
                .remove(KEY_ACTIVE_MOSQUE)
                .remove(KEY_ACTIVE_MOSQUE_ID)
                .putInt(KEY_OUTSIDE_STREAK, 0)
                .apply {
                    if (isManualOverride && !prevMosqueId.isNullOrBlank()) {
                        putString(KEY_MANUAL_OVERRIDE_ID, prevMosqueId)
                    } else if (!isManualOverride) {
                        remove(KEY_MANUAL_OVERRIDE_ID)
                    }
                }
                .commit()

            cancelEnterAlert(context)
            if (notify && !isManualOverride) {
                showRestoredSoundAlert(context, prevMosqueName)
            }
            true
        } catch (_: SecurityException) {
            p.edit()
                .putBoolean(KEY_SILENCED, false)
                .remove(KEY_ACTIVE_MOSQUE)
                .remove(KEY_ACTIVE_MOSQUE_ID)
                .commit()
            false
        }
    }

    fun ensureAlertChannels(context: Context) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager

        if (nm.getNotificationChannel(ENTER_ALERT_CHANNEL_ID) == null) {
            val enterCh = NotificationChannel(
                ENTER_ALERT_CHANNEL_ID,
                "تنبيه دخول المسجد (صامت)",
                NotificationManager.IMPORTANCE_HIGH
            ).apply {
                description = "تنبيه مرئي صامت عند تفعيل الوضع الصامت داخل المسجد"
                setSound(null, null)
                enableVibration(true)
                vibrationPattern = longArrayOf(0, 120, 80, 120)
                lockscreenVisibility = NotificationCompat.VISIBILITY_PUBLIC
                setShowBadge(true)
            }
            nm.createNotificationChannel(enterCh)
        }

        if (nm.getNotificationChannel(EXIT_ALERT_CHANNEL_ID) == null) {
            val exitCh = NotificationChannel(
                EXIT_ALERT_CHANNEL_ID,
                "تنبيه مغادرة المسجد",
                NotificationManager.IMPORTANCE_DEFAULT
            ).apply {
                description = "تنبيه لطيف عند إعادة الصوت بعد مغادرة المسجد"
                lockscreenVisibility = NotificationCompat.VISIBILITY_PUBLIC
                setShowBadge(false)
            }
            nm.createNotificationChannel(exitCh)
        }
    }

    private fun showEnteredSilentAlert(context: Context, mosqueName: String, mode: String) {
        if (!hasNotificationPermission(context)) return
        ensureAlertChannels(context)
        val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        nm.cancel(EXIT_ALERT_NOTIFICATION_ID)

        val launchIntent = Intent(context, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        val launchPi = PendingIntent.getActivity(
            context,
            10,
            launchIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val restoreIntent = Intent(context, MosqueActionReceiver::class.java).apply {
            action = MosqueActionReceiver.ACTION_RESTORE_SOUND
        }
        val restorePi = PendingIntent.getBroadcast(
            context,
            11,
            restoreIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val isVibrate = mode == "vibrate"
        val title = if (isVibrate) {
            "خشوعك أولاً • جوالك على الهزّاز"
        } else {
            "خشوعك أولاً • جوالك الآن صامت"
        }
        val modeWord = if (isVibrate) "وضع الاهتزاز" else "الوضع الصامت"
        val body = "تم تفعيل $modeWord تلقائياً داخل «$mosqueName» — تقبّل الله طاعتك، وسيُعاد الصوت فور مغادرتك."

        val notification = NotificationCompat.Builder(context, ENTER_ALERT_CHANNEL_ID)
            .setSmallIcon(R.mipmap.ic_launcher)
            .setContentTitle(title)
            .setContentText(body)
            .setStyle(NotificationCompat.BigTextStyle().bigText(body))
            .setPriority(NotificationCompat.PRIORITY_HIGH)
            .setCategory(NotificationCompat.CATEGORY_STATUS)
            .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
            .setSound(null)
            .setAutoCancel(true)
            .setContentIntent(launchPi)
            .addAction(0, "إعادة الصوت", restorePi)
            .build()

        nm.notify(ENTER_ALERT_NOTIFICATION_ID, notification)
    }

    private fun showRestoredSoundAlert(context: Context, mosqueName: String) {
        if (!hasNotificationPermission(context)) return
        ensureAlertChannels(context)
        val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager

        val launchIntent = Intent(context, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        val launchPi = PendingIntent.getActivity(
            context,
            12,
            launchIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val body = "تمت إعادة صوت جوالك تلقائياً بعد مغادرة «$mosqueName» — في حفظ الله."
        val notification = NotificationCompat.Builder(context, EXIT_ALERT_CHANNEL_ID)
            .setSmallIcon(R.mipmap.ic_launcher)
            .setContentTitle("تقبّل الله صلاتك")
            .setContentText(body)
            .setStyle(NotificationCompat.BigTextStyle().bigText(body))
            .setPriority(NotificationCompat.PRIORITY_DEFAULT)
            .setCategory(NotificationCompat.CATEGORY_STATUS)
            .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
            .setAutoCancel(true)
            .setContentIntent(launchPi)
            .build()

        nm.notify(EXIT_ALERT_NOTIFICATION_ID, notification)
    }

    fun cancelEnterAlert(context: Context) {
        val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        nm.cancel(ENTER_ALERT_NOTIFICATION_ID)
    }

    fun distanceMeters(lat1: Double, lng1: Double, lat2: Double, lng2: Double): Double {
        val r = 6_371_000.0
        val dLat = Math.toRadians(lat2 - lat1)
        val dLng = Math.toRadians(lng2 - lng1)
        val a = sin(dLat / 2.0).pow(2.0) +
            cos(Math.toRadians(lat1)) * cos(Math.toRadians(lat2)) *
            sin(dLng / 2.0).pow(2.0)
        val c = 2.0 * asin(sqrt(a.coerceIn(0.0, 1.0)))
        return r * c
    }

    fun isPointInPolygon(lat: Double, lng: Double, polygon: List<Pair<Double, Double>>): Boolean {
        if (polygon.size < 3) return false
        var inside = false
        var j = polygon.size - 1
        for (i in polygon.indices) {
            val yi = polygon[i].first
            val xi = polygon[i].second
            val yj = polygon[j].first
            val xj = polygon[j].second
            val denom = if ((yj - yi) == 0.0) 1e-12 else (yj - yi)
            val intersects = ((yi > lat) != (yj > lat)) &&
                (lng < (xj - xi) * (lat - yi) / denom + xi)
            if (intersects) inside = !inside
            j = i
        }
        return inside
    }

    fun distanceToSegmentMeters(
        pLat: Double,
        pLng: Double,
        a: Pair<Double, Double>,
        b: Pair<Double, Double>
    ): Double {
        val r = 6_371_000.0
        val cosLat = cos(Math.toRadians(pLat))
        val ax = Math.toRadians(a.second - pLng) * r * cosLat
        val ay = Math.toRadians(a.first - pLat) * r
        val bx = Math.toRadians(b.second - pLng) * r * cosLat
        val by = Math.toRadians(b.first - pLat) * r

        val dx = bx - ax
        val dy = by - ay
        val lenSq = dx * dx + dy * dy
        if (lenSq <= 1e-9) {
            return sqrt(ax * ax + ay * ay)
        }
        val t = (-(ax * dx + ay * dy) / lenSq).coerceIn(0.0, 1.0)
        val px = ax + t * dx
        val py = ay + t * dy
        return sqrt(px * px + py * py)
    }

    fun distanceToMosqueMeters(userLat: Double, userLng: Double, mosque: NativeMosque): Double {
        if (mosque.hasPolygon) {
            if (isPointInPolygon(userLat, userLng, mosque.polygon)) {
                return 0.0
            }
            var minEdge = Double.MAX_VALUE
            val n = mosque.polygon.size
            for (i in 0 until n) {
                val a = mosque.polygon[i]
                val b = mosque.polygon[(i + 1) % n]
                val d = distanceToSegmentMeters(userLat, userLng, a, b)
                if (d < minEdge) minEdge = d
            }
            return if (minEdge < Double.MAX_VALUE) minEdge else distanceMeters(userLat, userLng, mosque.lat, mosque.lng)
        }
        return distanceMeters(userLat, userLng, mosque.lat, mosque.lng)
    }
}
