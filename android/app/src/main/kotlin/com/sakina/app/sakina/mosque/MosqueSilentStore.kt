package com.sakina.app.sakina.mosque

import android.app.NotificationManager
import android.content.Context
import android.media.AudioManager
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
 * Shared state and safe DND / ringer controller for Sakina's automatic mosque silencing,
 * supporting both circular radii (global or per-mosque) and user-drawn polygon corners.
 */
object MosqueSilentStore {
    private const val PREFS_NAME = "sakina_mosque_prefs"

    private const val KEY_ENABLED = "enabled"
    private const val KEY_RADIUS = "radius_meters"
    private const val KEY_ACTION = "action_mode"
    private const val KEY_SILENCED = "is_silenced_by_sakina"
    private const val KEY_ACTIVE_MOSQUE = "active_mosque_name"
    private const val KEY_PREV_RINGER = "prev_ringer_mode"
    private const val KEY_PREV_FILTER = "prev_interruption_filter"
    private const val KEY_MOSQUES_JSON = "mosques_json"
    private const val KEY_LAST_FETCH_LAT = "last_fetch_lat"
    private const val KEY_LAST_FETCH_LNG = "last_fetch_lng"
    private const val KEY_LAST_FETCH_MS = "last_fetch_ms"

    const val DEFAULT_RADIUS = 45
    const val EXIT_HYSTERESIS_METERS = 35
    const val POLYGON_EDGE_BUFFER_METERS = 8.0

    private fun prefs(context: Context) =
        context.applicationContext.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)

    fun isEnabled(context: Context): Boolean = prefs(context).getBoolean(KEY_ENABLED, false)

    fun setEnabled(context: Context, enabled: Boolean) {
        prefs(context).edit().putBoolean(KEY_ENABLED, enabled).apply()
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
        prefs(context).edit().putString(KEY_MOSQUES_JSON, arr.toString()).apply()
    }

    fun saveMosquesJson(context: Context, json: String) {
        prefs(context).edit().putString(KEY_MOSQUES_JSON, json).apply()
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

    fun hasDndPermission(context: Context): Boolean {
        val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        return nm.isNotificationPolicyAccessGranted
    }

    fun getCurrentRingerMode(context: Context): Int {
        val am = context.getSystemService(Context.AUDIO_SERVICE) as AudioManager
        return am.ringerMode
    }

    /**
     * Switches phone to Silent (DND Alarms Only + RINGER_MODE_SILENT) or Vibrate,
     * saving the exact previous state only on initial transition.
     */
    fun enterSilentMode(context: Context, mosqueName: String, mode: String): Boolean {
        if (!hasDndPermission(context)) return false
        val am = context.getSystemService(Context.AUDIO_SERVICE) as AudioManager
        val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        val p = prefs(context)

        if (!p.getBoolean(KEY_SILENCED, false)) {
            p.edit()
                .putInt(KEY_PREV_RINGER, am.ringerMode)
                .putInt(KEY_PREV_FILTER, nm.currentInterruptionFilter)
                .apply()
        }

        return try {
            if (mode == "vibrate") {
                if (nm.currentInterruptionFilter != NotificationManager.INTERRUPTION_FILTER_ALL) {
                    nm.setInterruptionFilter(NotificationManager.INTERRUPTION_FILTER_ALL)
                }
                am.ringerMode = AudioManager.RINGER_MODE_VIBRATE
            } else {
                am.ringerMode = AudioManager.RINGER_MODE_SILENT
                nm.setInterruptionFilter(NotificationManager.INTERRUPTION_FILTER_ALARMS)
            }
            p.edit()
                .putBoolean(KEY_SILENCED, true)
                .putString(KEY_ACTIVE_MOSQUE, mosqueName)
                .apply()
            true
        } catch (_: SecurityException) {
            false
        }
    }

    /**
     * Restores the exact ringer & DND mode saved before Sakina silenced the phone.
     */
    fun restorePreviousSoundMode(context: Context): Boolean {
        val p = prefs(context)
        if (!p.getBoolean(KEY_SILENCED, false)) return false
        if (!hasDndPermission(context)) {
            p.edit().putBoolean(KEY_SILENCED, false).remove(KEY_ACTIVE_MOSQUE).apply()
            return false
        }

        val am = context.getSystemService(Context.AUDIO_SERVICE) as AudioManager
        val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        val prevRinger = p.getInt(KEY_PREV_RINGER, AudioManager.RINGER_MODE_NORMAL)
        val prevFilter = p.getInt(KEY_PREV_FILTER, NotificationManager.INTERRUPTION_FILTER_ALL)

        return try {
            nm.setInterruptionFilter(prevFilter)
            am.ringerMode = prevRinger
            p.edit()
                .putBoolean(KEY_SILENCED, false)
                .remove(KEY_ACTIVE_MOSQUE)
                .apply()
            true
        } catch (_: SecurityException) {
            p.edit().putBoolean(KEY_SILENCED, false).remove(KEY_ACTIVE_MOSQUE).apply()
            false
        }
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
