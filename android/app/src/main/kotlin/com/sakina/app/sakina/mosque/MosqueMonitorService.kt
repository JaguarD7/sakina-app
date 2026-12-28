package com.sakina.app.sakina.mosque

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.location.Location
import android.location.LocationListener
import android.location.LocationManager
import android.os.Build
import android.os.Bundle
import android.os.CancellationSignal
import android.os.Handler
import android.os.IBinder
import android.os.Looper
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
 * Rock-solid Foreground Service for Android Mosque Auto-Silent.
 *
 * Key reliability guarantees:
 * - Zero displacement threshold (`minDistance = 0f`) + immediate fresh active fix on start/check
 *   so users who are ALREADY inside a mosque are detected and silenced immediately.
 * - Indoor-friendly accuracy filter (accepts Wi-Fi/Cell/Fused fixes up to 150m indoors while
 *   preventing coarse pings from overwriting fresh GPS fixes).
 * - Actual system state verification: re-enforces silent mode if the phone reverted to Normal
 *   while still inside the mosque (unless the user tapped "إعادة الصوت" for this visit).
 * - 2-sample exit debounce so indoor GPS jitter never unsilences the phone mid-prayer.
 * - Never restores sound on unexpected OS service destruction (only on explicit disable/stop).
 * - Dedicated high-priority silent enter alert + soft exit alert Arabic notifications.
 */
class MosqueMonitorService : Service(), LocationListener {

    companion object {
        const val CHANNEL_ID = "sakina_mosque_guard"
        const val NOTIFICATION_ID = 4107

        const val ACTION_START = "com.sakina.app.sakina.MOSQUE_START"
        const val ACTION_CHECK_NOW = "com.sakina.app.sakina.MOSQUE_CHECK_NOW"
        const val ACTION_STOP_AND_RESTORE = "com.sakina.app.sakina.MOSQUE_STOP_AND_RESTORE"

        private const val LOCATION_INTERVAL_MS = 8_000L
        private const val WATCHDOG_INTERVAL_MS = 20_000L
        private const val STALE_FIX_THRESHOLD_MS = 25_000L
        private const val MAX_INITIAL_CACHE_AGE_MS = 5L * 60L * 1000L
        private const val HARD_MAX_ACCURACY_M = 250f
        private const val ENTRY_MAX_ACCURACY_M = 150f
        private const val EXIT_MAX_ACCURACY_M = 90f

        @Volatile
        var isRunning: Boolean = false
            private set

        private val OVERPASS_MIRRORS = listOf(
            "https://maps.mail.ru/osm/tools/overpass/api/interpreter",
            "https://overpass-api.de/api/interpreter",
            "https://overpass.kumi.systems/api/interpreter"
        )

        fun start(context: Context) {
            val intent = Intent(context, MosqueMonitorService::class.java).apply {
                action = ACTION_START
            }
            ContextCompat.startForegroundService(context, intent)
        }

        fun checkNow(context: Context) {
            val intent = Intent(context, MosqueMonitorService::class.java).apply {
                action = ACTION_CHECK_NOW
            }
            ContextCompat.startForegroundService(context, intent)
        }

        fun stopAndRestore(context: Context) {
            val intent = Intent(context, MosqueMonitorService::class.java).apply {
                action = ACTION_STOP_AND_RESTORE
            }
            if (isRunning) {
                context.startService(intent)
            } else {
                MosqueSilentStore.restorePreviousSoundMode(
                    context = context,
                    isManualOverride = false,
                    notify = false
                )
                MosqueSilentStore.clearManualOverride(context)
                context.stopService(Intent(context, MosqueMonitorService::class.java))
            }
        }

        fun stop(context: Context) {
            stopAndRestore(context)
        }

        fun refreshNotification(context: Context) {
            if (!isRunning) return
            val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            nm.notify(NOTIFICATION_ID, buildNotification(context))
        }

        private fun buildNotification(context: Context): Notification {
            ensureChannel(context)
            MosqueSilentStore.ensureAlertChannels(context)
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
                .setPriority(NotificationCompat.PRIORITY_LOW)
                .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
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
                val isVibrate = MosqueSilentStore.getActionMode(context) == "vibrate"
                val title = if (isVibrate) {
                    "وضع الاهتزاز نشط • $activeName"
                } else {
                    "الوضع الصامت نشط • $activeName"
                }
                builder
                    .setContentTitle(title)
                    .setContentText("سيُعاد الصوت تلقائياً فور مغادرة المسجد")
                    .addAction(0, "إعادة الصوت", restorePi)
            } else {
                builder
                    .setContentTitle("حارس المسجد نشط")
                    .setContentText("يراقب نطاق المساجد تلقائياً لتفعيل الوضع الصامت")
            }

            return builder.build()
        }

        private fun ensureChannel(context: Context) {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
                if (nm.getNotificationChannel(CHANNEL_ID) == null) {
                    val ch = NotificationChannel(
                        CHANNEL_ID,
                        "حالة حارس المسجد",
                        NotificationManager.IMPORTANCE_LOW
                    ).apply {
                        description = "إشعار هادئ لحالة مراقبة المساجد في الخلفية"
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
    private val mainHandler = Handler(Looper.getMainLooper())
    private var explicitStopRequested = false

    @Volatile
    private var bestLocation: Location? = null
    @Volatile
    private var lastLocationTimeMs: Long = 0L

    private val watchdogRunnable = object : Runnable {
        override fun run() {
            if (!isRunning || !MosqueSilentStore.isEnabled(this@MosqueMonitorService)) return
            val now = System.currentTimeMillis()
            val lastLoc = bestLocation
            if (lastLoc == null || (now - lastLocationTimeMs) > STALE_FIX_THRESHOLD_MS) {
                requestImmediateFix()
            }
            // Always re-evaluate using the best known fix so already-inside enforcement never sleeps.
            lastLoc?.let { evaluateGeofence(it.latitude, it.longitude, safeAccuracy(it)) }
            mainHandler.postDelayed(this, WATCHDOG_INTERVAL_MS)
        }
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onCreate() {
        super.onCreate()
        isRunning = true
        ensureChannel(this)
        MosqueSilentStore.ensureAlertChannels(this)
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val action = intent?.action ?: ACTION_START

        if (action == ACTION_STOP_AND_RESTORE || !MosqueSilentStore.isEnabled(this)) {
            explicitStopRequested = true
            MosqueSilentStore.restorePreviousSoundMode(
                context = this,
                isManualOverride = false,
                notify = false
            )
            MosqueSilentStore.clearManualOverride(this)
            stopSelf()
            return START_NOT_STICKY
        }

        if (!MosqueSilentStore.hasLocationPermission(this)) {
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
        scheduleWatchdog()

        // Immediately check freshest cached fix + request an active fresh GPS/Fused fix
        // so entering/starting while ALREADY inside a mosque silences within seconds.
        seedFromBestLastKnownLocation()
        requestImmediateFix()

        if (action == ACTION_CHECK_NOW) {
            bestLocation?.let { loc ->
                evaluateGeofence(loc.latitude, loc.longitude, safeAccuracy(loc))
            }
        }

        return START_STICKY
    }

    private fun scheduleWatchdog() {
        mainHandler.removeCallbacks(watchdogRunnable)
        mainHandler.postDelayed(watchdogRunnable, WATCHDOG_INTERVAL_MS)
    }

    @Suppress("MissingPermission")
    private fun startLocationUpdates() {
        if (!MosqueSilentStore.hasLocationPermission(this)) return
        val lm = getSystemService(Context.LOCATION_SERVICE) as LocationManager
        locationManager = lm
        try {
            lm.removeUpdates(this)
        } catch (_: Exception) {}

        val providers = enabledProviders(lm)
        for (provider in providers) {
            try {
                // minDistance = 0f guarantees updates even if user is already standing/sitting inside the mosque.
                lm.requestLocationUpdates(
                    provider,
                    LOCATION_INTERVAL_MS,
                    0f,
                    this,
                    Looper.getMainLooper()
                )
            } catch (_: Exception) {}
        }
    }

    private fun enabledProviders(lm: LocationManager): List<String> = buildList {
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

    @Suppress("MissingPermission")
    private fun seedFromBestLastKnownLocation() {
        if (!MosqueSilentStore.hasLocationPermission(this)) return
        val lm = locationManager ?: (getSystemService(Context.LOCATION_SERVICE) as LocationManager)
        val now = System.currentTimeMillis()
        var best: Location? = null
        for (provider in enabledProviders(lm)) {
            val loc = try {
                lm.getLastKnownLocation(provider)
            } catch (_: Exception) { null } ?: continue
            if (!isValidCoordinate(loc)) continue
            val age = now - loc.time
            if (age > MAX_INITIAL_CACHE_AGE_MS && loc.time > 0L) continue
            if (best == null || isBetterLocation(loc, best)) {
                best = loc
            }
        }
        if (best != null) {
            handleLocation(best)
        }
    }

    @Suppress("MissingPermission", "DEPRECATION")
    private fun requestImmediateFix() {
        if (!MosqueSilentStore.hasLocationPermission(this)) return
        val lm = locationManager ?: (getSystemService(Context.LOCATION_SERVICE) as LocationManager)
        val providers = enabledProviders(lm)
        if (providers.isEmpty()) return

        for (provider in providers) {
            try {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                    val cancel = CancellationSignal()
                    lm.getCurrentLocation(provider, cancel, mainExecutor) { loc ->
                        if (loc != null) handleLocation(loc)
                    }
                    mainHandler.postDelayed({
                        try { cancel.cancel() } catch (_: Exception) {}
                    }, 10_000L)
                } else {
                    lm.requestSingleUpdate(provider, this, Looper.getMainLooper())
                }
            } catch (_: Exception) {}
        }
    }

    override fun onLocationChanged(location: Location) {
        handleLocation(location)
    }

    @Deprecated("Deprecated in Java")
    override fun onStatusChanged(provider: String?, status: Int, extras: Bundle?) {}
    override fun onProviderEnabled(provider: String) {
        requestImmediateFix()
    }
    override fun onProviderDisabled(provider: String) {}

    private fun isValidCoordinate(loc: Location): Boolean {
        if (loc.latitude == 0.0 && loc.longitude == 0.0) return false
        if (loc.latitude.isNaN() || loc.longitude.isNaN()) return false
        if (loc.hasAccuracy() && loc.accuracy > HARD_MAX_ACCURACY_M) return false
        return true
    }

    private fun safeAccuracy(loc: Location): Float =
        if (loc.hasAccuracy() && loc.accuracy > 0f) loc.accuracy else 25f

    private fun isBetterLocation(candidate: Location, current: Location): Boolean {
        val timeDelta = candidate.time - current.time
        val isMuchNewer = timeDelta > 45_000L
        val isMuchOlder = timeDelta < -45_000L
        if (isMuchNewer) return true
        if (isMuchOlder) return false

        val accDelta = safeAccuracy(candidate) - safeAccuracy(current)
        val isMoreAccurate = accDelta <= 0f
        val isSlightlyLessAccurate = accDelta <= 25f
        return isMoreAccurate || (timeDelta > 0L && isSlightlyLessAccurate)
    }

    private fun handleLocation(location: Location) {
        if (!isValidCoordinate(location)) return

        val prev = bestLocation
        if (prev != null) {
            val ageMs = System.currentTimeMillis() - lastLocationTimeMs
            // Do not let a noisy indoor cell ping replace a fresh crisp GPS fix (<45s).
            if (ageMs < 45_000L && safeAccuracy(location) > 100f && safeAccuracy(prev) <= 40f) {
                return
            }
        }

        bestLocation = location
        lastLocationTimeMs = System.currentTimeMillis()

        val lat = location.latitude
        val lng = location.longitude
        val acc = safeAccuracy(location)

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

        evaluateGeofence(lat, lng, acc)
    }

    private fun evaluateGeofence(lat: Double, lng: Double, accuracyMeters: Float) {
        if (!MosqueSilentStore.isEnabled(this)) return
        val mosques = MosqueSilentStore.getMosques(this)
        if (mosques.isEmpty()) {
            MosqueSilentStore.recordLocationCheck(this, lat, lng, accuracyMeters, null, null)
            return
        }

        val globalRadius = MosqueSilentStore.getRadiusMeters(this).toDouble()
        val hysteresis = MosqueSilentStore.EXIT_HYSTERESIS_METERS.toDouble()
        val actionMode = MosqueSilentStore.getActionMode(this)
        val isSilencedFlag = MosqueSilentStore.isSilencedBySakina(this)
        val manualOverrideId = MosqueSilentStore.getManualOverrideMosqueId(this)

        var nearestAny: NativeMosque? = null
        var minAnyDist = Double.MAX_VALUE
        var nearestTriggered: NativeMosque? = null
        var minTriggeredDist = Double.MAX_VALUE
        var anyWithinExitZone = false
        var farOutsideAll = true

        val allowEntryBuffer = accuracyMeters <= 80f
        val canTriggerEntry = accuracyMeters <= ENTRY_MAX_ACCURACY_M

        for (m in mosques) {
            val d = MosqueSilentStore.distanceToMosqueMeters(lat, lng, m)
            if (d < minAnyDist) {
                minAnyDist = d
                nearestAny = m
            }

            if (m.hasPolygon) {
                val insidePoly = MosqueSilentStore.isPointInPolygon(lat, lng, m.polygon)
                val edgeBuf = if (allowEntryBuffer) MosqueSilentStore.POLYGON_EDGE_BUFFER_METERS else 4.0
                if (canTriggerEntry && (insidePoly || d <= edgeBuf)) {
                    anyWithinExitZone = true
                    farOutsideAll = false
                    if (d < minTriggeredDist) {
                        minTriggeredDist = d
                        nearestTriggered = m
                    }
                } else if (d <= hysteresis) {
                    anyWithinExitZone = true
                    farOutsideAll = false
                } else if (d <= hysteresis + 25.0) {
                    farOutsideAll = false
                }
            } else {
                val eff = m.effectiveRadius(globalRadius)
                val entryRadius = eff + if (allowEntryBuffer) MosqueSilentStore.CIRCLE_INDOOR_BUFFER_METERS else 0.0
                if (canTriggerEntry && d <= entryRadius) {
                    anyWithinExitZone = true
                    farOutsideAll = false
                    if (d < minTriggeredDist) {
                        minTriggeredDist = d
                        nearestTriggered = m
                    }
                } else if (d <= eff + hysteresis) {
                    anyWithinExitZone = true
                    farOutsideAll = false
                } else if (d <= eff + hysteresis + 25.0) {
                    farOutsideAll = false
                }
            }
        }

        MosqueSilentStore.recordLocationCheck(
            context = this,
            lat = lat,
            lng = lng,
            accuracyMeters = accuracyMeters,
            nearestName = nearestAny?.nameAr,
            nearestDistMeters = if (minAnyDist.isFinite()) minAnyDist else null
        )

        if (nearestTriggered != null) {
            MosqueSilentStore.setOutsideStreak(this, 0)

            // Respect user's intentional "إعادة الصوت" tap ONLY for this mosque until they exit.
            if (manualOverrideId != null && manualOverrideId == nearestTriggered.id) {
                return
            }

            val actuallySilenced = MosqueSilentStore.isEffectivelySilenced(this, actionMode)
            val alreadyTrackedByUs = isSilencedFlag &&
                MosqueSilentStore.getActiveMosqueId(this) == nearestTriggered.id

            if (!isSilencedFlag || !actuallySilenced) {
                // Only send popup alert on fresh entry (or when previously not tracked for this mosque),
                // while silently re-enforcing mute if Android/user flipped ringer back mid-prayer.
                val shouldNotify = !alreadyTrackedByUs
                val changed = MosqueSilentStore.enterSilentMode(
                    context = this,
                    mosqueName = nearestTriggered.nameAr,
                    mode = actionMode,
                    mosqueId = nearestTriggered.id,
                    notify = shouldNotify
                )
                if (changed) {
                    refreshNotification(this)
                }
            }
            return
        }

        // Outside all entry zones
        if (!anyWithinExitZone && accuracyMeters <= EXIT_MAX_ACCURACY_M) {
            val nextStreak = MosqueSilentStore.getOutsideStreak(this) + 1
            MosqueSilentStore.setOutsideStreak(this, nextStreak)

            val confirmedExit = nextStreak >= 2 || (farOutsideAll && accuracyMeters <= 25f)
            if (confirmedExit) {
                MosqueSilentStore.clearManualOverride(this)
                if (isSilencedFlag) {
                    val restored = MosqueSilentStore.restorePreviousSoundMode(
                        context = this,
                        isManualOverride = false,
                        notify = true
                    )
                    if (restored) {
                        refreshNotification(this)
                    }
                }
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
                    val existing = MosqueSilentStore.getMosques(this)
                    val customs = existing.filter { it.isCustom }
                    val activeId = MosqueSilentStore.getActiveMosqueId(this)
                    val activeFallback = if (activeId != null &&
                        MosqueSilentStore.isSilencedBySakina(this) &&
                        customs.none { it.id == activeId } &&
                        merged.none { it.id == activeId }
                    ) {
                        existing.filter { it.id == activeId }
                    } else {
                        emptyList()
                    }
                    MosqueSilentStore.saveMosques(this, customs + activeFallback + merged)
                    MosqueSilentStore.markFetched(this, lat, lng)
                    bestLocation?.let { loc ->
                        evaluateGeofence(loc.latitude, loc.longitude, safeAccuracy(loc))
                    } ?: evaluateGeofence(lat, lng, 35f)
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
                setRequestProperty("User-Agent", "SakinaIslamicApp/2.5")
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
                    setRequestProperty("User-Agent", "SakinaIslamicApp/2.5")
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
        mainHandler.removeCallbacksAndMessages(null)
        try {
            locationManager?.removeUpdates(this)
        } catch (_: Exception) {}
        fetchExecutor.shutdownNow()
        // CRITICAL: Never restore sound if Android killed/restarted the service mid-prayer!
        // Only restore when explicitly stopped or disabled by the user.
        if ((explicitStopRequested || !MosqueSilentStore.isEnabled(this)) &&
            MosqueSilentStore.isSilencedBySakina(this)
        ) {
            MosqueSilentStore.restorePreviousSoundMode(
                context = this,
                isManualOverride = false,
                notify = false
            )
        }
        super.onDestroy()
    }
}
