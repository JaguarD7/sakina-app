package com.sakina.app.sakina.mosque

import android.Manifest
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.content.pm.ServiceInfo
import android.location.Location
import android.location.LocationListener
import android.location.LocationManager
import android.os.Build
import android.os.Bundle
import android.os.IBinder
import androidx.core.app.NotificationCompat
import androidx.core.content.ContextCompat
import com.sakina.app.sakina.MainActivity
import com.sakina.app.sakina.R
import org.json.JSONObject
import java.net.HttpURLConnection
import java.net.URL
import java.net.URLEncoder
import java.util.concurrent.Executors
import java.util.concurrent.atomic.AtomicBoolean

/**
 * Lightweight Foreground Service that discovers nearby mosques automatically via
 * Esri ArcGIS World GeocodeServer (commercial POIs) + expanded OpenStreetMap Overpass mirrors,
 * silences the device upon entering a mosque circle or user-drawn polygon zone, and restores
 * the previous sound mode on exit (with hysteresis to avoid flicker).
 */
class MosqueMonitorService : Service(), LocationListener {

    companion object {
        const val CHANNEL_ID = "sakina_mosque_guard"
        const val NOTIFICATION_ID = 4107

        @Volatile
        var isRunning: Boolean = false
            private set

        private val OVERPASS_MIRRORS = listOf(
            "https://maps.mail.ru/osm/tools/overpass/api/interpreter",
            "https://overpass-api.de/api/interpreter",
            "https://overpass.kumi.systems/api/interpreter"
        )

        fun start(context: Context) {
            val intent = Intent(context, MosqueMonitorService::class.java)
            ContextCompat.startForegroundService(context, intent)
        }

        fun stop(context: Context) {
            val intent = Intent(context, MosqueMonitorService::class.java)
            context.stopService(intent)
        }

        fun refreshNotification(context: Context) {
            if (!isRunning) return
            val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            nm.notify(NOTIFICATION_ID, buildNotification(context))
        }

        private fun buildNotification(context: Context): Notification {
            ensureChannel(context)
            val isSilenced = MosqueSilentStore.isSilencedBySakina(context)
            val activeName = MosqueSilentStore.getActiveMosqueName(context) ?: "المسجد"

            val launchIntent = Intent(context, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP
            }
            val launchPi = PendingIntent.getActivity(
                context,
                0,
                launchIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )

            val builder = NotificationCompat.Builder(context, CHANNEL_ID)
                .setSmallIcon(R.mipmap.ic_launcher)
                .setOngoing(true)
                .setSilent(true)
                .setPriority(NotificationCompat.PRIORITY_MIN)
                .setContentIntent(launchPi)

            if (isSilenced) {
                val restoreIntent = Intent(context, MosqueActionReceiver::class.java).apply {
                    action = MosqueActionReceiver.ACTION_RESTORE_SOUND
                }
                val restorePi = PendingIntent.getBroadcast(
                    context,
                    1,
                    restoreIntent,
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
                )
                builder
                    .setContentTitle("الوضع الصامت نشط • $activeName")
                    .setContentText("سيُعاد الصوت تلقائياً فور مغادرة المسجد")
                    .addAction(0, "إعادة الصوت", restorePi)
            } else {
                builder
                    .setContentTitle("حارس المسجد نشط")
                    .setContentText("يتعرف تلقائياً على المساجد القريبة لتفعيل الصامت")
            }

            return builder.build()
        }

        private fun ensureChannel(context: Context) {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
                if (nm.getNotificationChannel(CHANNEL_ID) == null) {
                    val ch = NotificationChannel(
                        CHANNEL_ID,
                        "الوضع الصامت في المسجد",
                        NotificationManager.IMPORTANCE_MIN
                    ).apply {
                        description = "إشعار هادئ لحارس المسجد التلقائي"
                        setShowBadge(false)
                        enableVibration(false)
                        setSound(null, null)
                    }
                    nm.createNotificationChannel(ch)
                }
            }
        }
    }

    private var locationManager: LocationManager? = null
    private val fetchExecutor = Executors.newSingleThreadExecutor()
    private val isFetching = AtomicBoolean(false)

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onCreate() {
        super.onCreate()
        isRunning = true
        ensureChannel(this)
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (!hasLocationPermission()) {
            stopSelf()
            return START_NOT_STICKY
        }

        val notification = buildNotification(this)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            startForeground(
                NOTIFICATION_ID,
                notification,
                ServiceInfo.FOREGROUND_SERVICE_TYPE_LOCATION
            )
        } else {
            startForeground(NOTIFICATION_ID, notification)
        }

        startLocationUpdates()
        return START_STICKY
    }

    private fun hasLocationPermission(): Boolean {
        val fine = ContextCompat.checkSelfPermission(
            this, Manifest.permission.ACCESS_FINE_LOCATION
        ) == PackageManager.PERMISSION_GRANTED
        val coarse = ContextCompat.checkSelfPermission(
            this, Manifest.permission.ACCESS_COARSE_LOCATION
        ) == PackageManager.PERMISSION_GRANTED
        return fine || coarse
    }

    @Suppress("MissingPermission")
    private fun startLocationUpdates() {
        if (!hasLocationPermission()) return
        val lm = getSystemService(Context.LOCATION_SERVICE) as LocationManager
        locationManager = lm
        try {
            lm.removeUpdates(this)
        } catch (_: Exception) {}

        val providers = buildList {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S &&
                lm.allProviders.contains(LocationManager.FUSED_PROVIDER)
            ) {
                add(LocationManager.FUSED_PROVIDER)
            }
            if (lm.allProviders.contains(LocationManager.GPS_PROVIDER)) {
                add(LocationManager.GPS_PROVIDER)
            }
            if (lm.allProviders.contains(LocationManager.NETWORK_PROVIDER)) {
                add(LocationManager.NETWORK_PROVIDER)
            }
        }

        for (provider in providers) {
            try {
                lm.requestLocationUpdates(provider, 20_000L, 12f, this)
                lm.getLastKnownLocation(provider)?.let { handleLocation(it) }
            } catch (_: Exception) {}
        }
    }

    override fun onLocationChanged(location: Location) {
        handleLocation(location)
    }

    @Deprecated("Deprecated in Java")
    override fun onStatusChanged(provider: String?, status: Int, extras: Bundle?) {}
    override fun onProviderEnabled(provider: String) {}
    override fun onProviderDisabled(provider: String) {}

    private fun handleLocation(location: Location) {
        // Ignore very coarse fixes so passing streets don't cause false silencing.
        if (location.hasAccuracy() && location.accuracy > 75f) return

        val lat = location.latitude
        val lng = location.longitude

        val now = System.currentTimeMillis()
        val lastMs = MosqueSilentStore.getLastFetchMs(this)
        val movedDist = if (lastMs == 0L) {
            Double.MAX_VALUE
        } else {
            MosqueSilentStore.distanceMeters(
                lat, lng,
                MosqueSilentStore.getLastFetchLat(this),
                MosqueSilentStore.getLastFetchLng(this)
            )
        }

        if (lastMs == 0L || movedDist > 800.0 || (now - lastMs) > 6L * 60L * 60L * 1000L) {
            refreshNearbyMosquesAsync(lat, lng)
        }

        evaluateGeofence(lat, lng)
    }

    private fun evaluateGeofence(lat: Double, lng: Double) {
        if (!MosqueSilentStore.isEnabled(this)) return
        val mosques = MosqueSilentStore.getMosques(this)
        if (mosques.isEmpty()) return

        val globalRadius = MosqueSilentStore.getRadiusMeters(this).toDouble()
        val hysteresis = MosqueSilentStore.EXIT_HYSTERESIS_METERS.toDouble()
        val isSilenced = MosqueSilentStore.isSilencedBySakina(this)

        var nearestTriggered: NativeMosque? = null
        var minTriggeredDist = Double.MAX_VALUE
        var anyWithinExitZone = false

        for (m in mosques) {
            val d = MosqueSilentStore.distanceToMosqueMeters(lat, lng, m)
            if (m.hasPolygon) {
                val insidePoly = MosqueSilentStore.isPointInPolygon(lat, lng, m.polygon)
                if (insidePoly || d <= MosqueSilentStore.POLYGON_EDGE_BUFFER_METERS) {
                    anyWithinExitZone = true
                    if (d < minTriggeredDist) {
                        minTriggeredDist = d
                        nearestTriggered = m
                    }
                } else if (d <= hysteresis) {
                    anyWithinExitZone = true
                }
            } else {
                val eff = m.effectiveRadius(globalRadius)
                if (d <= eff) {
                    anyWithinExitZone = true
                    if (d < minTriggeredDist) {
                        minTriggeredDist = d
                        nearestTriggered = m
                    }
                } else if (d <= eff + hysteresis) {
                    anyWithinExitZone = true
                }
            }
        }

        if (!isSilenced && nearestTriggered != null) {
            val changed = MosqueSilentStore.enterSilentMode(
                this,
                nearestTriggered.nameAr,
                MosqueSilentStore.getActionMode(this)
            )
            if (changed) {
                refreshNotification(this)
            }
        } else if (isSilenced && !anyWithinExitZone) {
            val restored = MosqueSilentStore.restorePreviousSoundMode(this)
            if (restored) {
                refreshNotification(this)
            }
        }
    }

    private fun refreshNearbyMosquesAsync(lat: Double, lng: Double) {
        if (!isFetching.compareAndSet(false, true)) return
        fetchExecutor.execute {
            try {
                val esriList = fetchEsri(lat, lng)
                val osmList = fetchOverpass(lat, lng)
                val merged = mergeMosques(esriList, osmList)
                if (merged.isNotEmpty()) {
                    val customs = MosqueSilentStore.getMosques(this).filter { it.isCustom }
                    MosqueSilentStore.saveMosques(this, customs + merged)
                    MosqueSilentStore.markFetched(this, lat, lng)
                    evaluateGeofence(lat, lng)
                }
            } finally {
                isFetching.set(false)
            }
        }
    }

    private fun fetchEsri(lat: Double, lng: Double): List<NativeMosque> {
        return try {
            val urlStr =
                "https://geocode.arcgis.com/arcgis/rest/services/World/GeocodeServer/findAddressCandidates" +
                    "?f=json&category=Mosque&location=$lng,$lat&distance=3000&maxLocations=50" +
                    "&outFields=PlaceName,Place_addr,Type&langCode=ar"
            val conn = (URL(urlStr).openConnection() as HttpURLConnection).apply {
                requestMethod = "GET"
                connectTimeout = 8_000
                readTimeout = 10_000
                setRequestProperty("User-Agent", "SakinaIslamicApp/2.1")
            }
            if (conn.responseCode in 200..299) {
                val body = conn.inputStream.bufferedReader().use { it.readText() }
                conn.disconnect()
                parseEsri(body, lat, lng)
            } else {
                conn.disconnect()
                emptyList()
            }
        } catch (_: Exception) {
            emptyList()
        }
    }

    private fun parseEsri(body: String, userLat: Double, userLng: Double): List<NativeMosque> {
        return try {
            val root = JSONObject(body)
            val candidates = root.optJSONArray("candidates") ?: return emptyList()
            val results = ArrayList<NativeMosque>()
            for (i in 0 until candidates.length()) {
                val c = candidates.optJSONObject(i) ?: continue
                val loc = c.optJSONObject("location") ?: continue
                val x = loc.optDouble("x", Double.NaN)
                val y = loc.optDouble("y", Double.NaN)
                if (x.isNaN() || y.isNaN()) continue
                if (MosqueSilentStore.distanceMeters(userLat, userLng, y, x) > 3500.0) continue

                val attrs = c.optJSONObject("attributes")
                val placeName = attrs?.optString("PlaceName").takeUnless { it.isNullOrBlank() }
                    ?: c.optString("address").takeUnless { it.isNullOrBlank() }
                    ?: "مسجد قريب"
                val addr = attrs?.optString("Place_addr").takeUnless { it.isNullOrBlank() }
                results.add(
                    NativeMosque(
                        id = "esri_${"%.5f".format(y)}_${"%.5f".format(x)}",
                        nameAr = placeName,
                        nameEn = placeName,
                        lat = y,
                        lng = x,
                        isCustom = false,
                        source = "esri",
                        address = addr
                    )
                )
            }
            results
        } catch (_: Exception) {
            emptyList()
        }
    }

    private fun fetchOverpass(lat: Double, lng: Double): List<NativeMosque> {
        val query =
            "[out:json][timeout:10];(" +
                "node[\"amenity\"=\"place_of_worship\"][\"religion\"=\"muslim\"](around:3000,$lat,$lng);" +
                "way[\"amenity\"=\"place_of_worship\"][\"religion\"=\"muslim\"](around:3000,$lat,$lng);" +
                "relation[\"amenity\"=\"place_of_worship\"][\"religion\"=\"muslim\"](around:3000,$lat,$lng);" +
                "node[\"building\"=\"mosque\"](around:3000,$lat,$lng);" +
                "way[\"building\"=\"mosque\"](around:3000,$lat,$lng);" +
                ");out center tags 120;"
        val encoded = "data=" + URLEncoder.encode(query, "UTF-8")

        for (mirror in OVERPASS_MIRRORS) {
            try {
                val conn = (URL(mirror).openConnection() as HttpURLConnection).apply {
                    requestMethod = "POST"
                    doOutput = true
                    connectTimeout = 8_000
                    readTimeout = 12_000
                    setRequestProperty("User-Agent", "SakinaIslamicApp/2.1")
                    setRequestProperty("Content-Type", "application/x-www-form-urlencoded")
                }
                conn.outputStream.use { it.write(encoded.toByteArray(Charsets.UTF_8)) }
                if (conn.responseCode in 200..299) {
                    val body = conn.inputStream.bufferedReader().use { it.readText() }
                    conn.disconnect()
                    val parsed = parseOverpass(body)
                    if (parsed.isNotEmpty()) return parsed
                } else {
                    conn.disconnect()
                }
            } catch (_: Exception) {
                // Try next mirror silently
            }
        }
        return emptyList()
    }

    private fun parseOverpass(body: String): List<NativeMosque> {
        return try {
            val root = JSONObject(body)
            val elements = root.optJSONArray("elements") ?: return emptyList()
            val results = ArrayList<NativeMosque>()
            for (i in 0 until elements.length()) {
                val el = elements.optJSONObject(i) ?: continue
                val tags = el.optJSONObject("tags")
                val lat = if (el.has("lat")) {
                    el.optDouble("lat")
                } else {
                    el.optJSONObject("center")?.optDouble("lat") ?: continue
                }
                val lng = if (el.has("lon")) {
                    el.optDouble("lon")
                } else {
                    el.optJSONObject("center")?.optDouble("lon") ?: continue
                }
                val nameAr = tags?.optString("name:ar").takeUnless { it.isNullOrBlank() }
                    ?: tags?.optString("name").takeUnless { it.isNullOrBlank() }
                    ?: "مسجد قريب"
                val nameEn = tags?.optString("name:en").takeUnless { it.isNullOrBlank() }
                    ?: tags?.optString("name").takeUnless { it.isNullOrBlank() }
                    ?: "Nearby Mosque"
                val id = "osm_${el.optString("type", "n")}_${el.optLong("id", i.toLong())}"
                results.add(NativeMosque(id, nameAr, nameEn, lat, lng, isCustom = false, source = "osm"))
            }
            results
        } catch (_: Exception) {
            emptyList()
        }
    }

    private fun mergeMosques(esri: List<NativeMosque>, osm: List<NativeMosque>): List<NativeMosque> {
        val merged = ArrayList<NativeMosque>(esri)
        for (c in osm) {
            val idx = merged.indexOfFirst {
                MosqueSilentStore.distanceMeters(it.lat, it.lng, c.lat, c.lng) < 35.0
            }
            if (idx == -1) {
                merged.add(c)
            } else {
                val existing = merged[idx]
                val existingGeneric = existing.nameAr == "مسجد قريب" || existing.nameAr == "مسجد"
                val candidateGeneric = c.nameAr == "مسجد قريب" || c.nameAr == "مسجد"
                merged[idx] = existing.copy(
                    nameAr = if (existingGeneric && !candidateGeneric) c.nameAr else existing.nameAr,
                    source = "merged"
                )
            }
        }
        return merged
    }

    override fun onDestroy() {
        isRunning = false
        try {
            locationManager?.removeUpdates(this)
        } catch (_: Exception) {}
        fetchExecutor.shutdownNow()
        if (MosqueSilentStore.isSilencedBySakina(this)) {
            MosqueSilentStore.restorePreviousSoundMode(this)
        }
        super.onDestroy()
    }
}
