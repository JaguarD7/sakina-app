package com.sakina.app.sakina.widgets

import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.net.Uri
import android.os.Build
import androidx.core.app.NotificationCompat
import com.sakina.app.sakina.MainActivity
import com.sakina.app.sakina.R
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

/**
 * Displays a calm, ongoing Lock-Screen prayer countdown bar with Android's native
 * ticking Chronometer (`HH:MM:SS`) and the full 5 daily prayer times on expand —
 * working universally on every Android lock screen (Samsung, Pixel, Xiaomi, etc.).
 */
object LockScreenPrayerHelper {
    const val CHANNEL_ID = "sakina_lockscreen_prayer_v1"
    const val NOTIFICATION_ID = 4208
    private const val PREFS_NAME = "HomeWidgetPreferences"

    private fun ensureChannel(context: Context) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            if (nm.getNotificationChannel(CHANNEL_ID) == null) {
                val ch = NotificationChannel(
                    CHANNEL_ID,
                    "شريط الصلاة في شاشة القفل",
                    NotificationManager.IMPORTANCE_LOW
                ).apply {
                    description = "يعرض الصلاة القادمة والعد التنازلي ومواقيت اليوم في شاشة القفل"
                    setShowBadge(false)
                    enableVibration(false)
                    setSound(null, null)
                    lockscreenVisibility = android.app.Notification.VISIBILITY_PUBLIC
                }
                nm.createNotificationChannel(ch)
            }
        }
    }

    fun refresh(context: Context) {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val enabled = prefs.getBoolean("lock_screen_prayer_enabled", true)
        if (!enabled) {
            cancel(context)
            return
        }

        ensureChannel(context)

        val city = prefs.getString("city_name", "الرياض") ?: "الرياض"
        val hijri = prefs.getString("hijri_date", "") ?: ""
        val fajr = prefs.getString("fajr_time", "--:--") ?: "--:--"
        val dhuhr = prefs.getString("dhuhr_time", "--:--") ?: "--:--"
        val asr = prefs.getString("asr_time", "--:--") ?: "--:--"
        val maghrib = prefs.getString("maghrib_time", "--:--") ?: "--:--"
        val isha = prefs.getString("isha_time", "--:--") ?: "--:--"

        var nextName = prefs.getString("next_prayer_name", "الصلاة القادمة") ?: "الصلاة القادمة"
        var nextTime = prefs.getString("next_prayer_time", "--:--") ?: "--:--"
        var targetEpochMs = readLongCompat(prefs, "next_prayer_epoch_ms", 0L)

        val nowMs = System.currentTimeMillis()
        val csv = prefs.getString("prayer_epochs_csv", null)
        if (!csv.isNullOrBlank()) {
            val parsed = csv.split(",").mapNotNull { part ->
                val kv = part.split("|")
                if (kv.size == 2) {
                    val ep = kv[1].toLongOrNull()
                    if (ep != null) Pair(kv[0], ep) else null
                } else null
            }
            val next = parsed.firstOrNull { it.second > nowMs }
            if (next != null) {
                nextName = next.first
                targetEpochMs = next.second
                nextTime = SimpleDateFormat("hh:mm a", Locale("ar")).format(Date(next.second))
                    .replace("AM", "ص").replace("PM", "م")
            }
        }

        val launchIntent = Intent(context, MainActivity::class.java).apply {
            action = Intent.ACTION_VIEW
            data = Uri.parse("sakina://prayers")
            flags = Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        val pi = PendingIntent.getActivity(
            context,
            4208,
            launchIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val title = "صلاة $nextName • $nextTime ($city)"
        val summaryLine = "الفجر $fajr  |  الظهر $dhuhr  |  العصر $asr  |  المغرب $maghrib  |  العشاء $isha"
        val expandedText = buildString {
            append(summaryLine)
            if (hijri.isNotBlank()) {
                append("\n")
                append(hijri)
            }
        }

        val builder = NotificationCompat.Builder(context, CHANNEL_ID)
            .setSmallIcon(R.mipmap.ic_launcher)
            .setContentTitle(title)
            .setContentText("الفجر $fajr • الظهر $dhuhr • العصر $asr • المغرب $maghrib • العشاء $isha")
            .setStyle(NotificationCompat.BigTextStyle().bigText(expandedText))
            .setOngoing(true)
            .setSilent(true)
            .setOnlyAlertOnce(true)
            .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
            .setPriority(NotificationCompat.PRIORITY_LOW)
            .setCategory(NotificationCompat.CATEGORY_EVENT)
            .setContentIntent(pi)

        if (targetEpochMs > nowMs) {
            builder.setShowWhen(true)
            builder.setWhen(targetEpochMs)
            builder.setUsesChronometer(true)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
                builder.setChronometerCountDown(true)
            }
        }

        try {
            val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            nm.notify(NOTIFICATION_ID, builder.build())
        } catch (_: SecurityException) {
            // POST_NOTIFICATIONS not granted yet; safe no-op.
        }
    }

    fun cancel(context: Context) {
        val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        nm.cancel(NOTIFICATION_ID)
    }

    private fun readLongCompat(prefs: SharedPreferences, key: String, default: Long): Long {
        return try {
            prefs.getLong(key, default)
        } catch (_: ClassCastException) {
            try {
                prefs.getInt(key, default.toInt()).toLong()
            } catch (_: Exception) {
                default
            }
        }
    }
}
