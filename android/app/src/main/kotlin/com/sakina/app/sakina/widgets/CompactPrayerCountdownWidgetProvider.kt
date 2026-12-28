package com.sakina.app.sakina.widgets

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.net.Uri
import android.os.Build
import android.os.SystemClock
import android.widget.RemoteViews
import com.sakina.app.sakina.MainActivity
import com.sakina.app.sakina.R
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

class CompactPrayerCountdownWidgetProvider : HomeWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences
    ) {
        var nextName = widgetData.getString("next_prayer_name", "الصلاة القادمة") ?: "الصلاة القادمة"
        var nextTime = widgetData.getString("next_prayer_time", "--:--") ?: "--:--"
        var targetEpochMs = readLongCompat(widgetData, "next_prayer_epoch_ms", 0L)

        val csv = widgetData.getString("prayer_epochs_csv", null)
        if (!csv.isNullOrBlank()) {
            val nowMs = System.currentTimeMillis()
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

        val nowMs = System.currentTimeMillis()
        val remainingMs = (targetEpochMs - nowMs).coerceAtLeast(0L)
        val chronometerBase = SystemClock.elapsedRealtime() + remainingMs

        val pendingIntent = HomeWidgetLaunchIntent.getActivity(
            context,
            MainActivity::class.java,
            Uri.parse("sakina://prayers")
        )

        for (appWidgetId in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.widget_compact_prayer).apply {
                setTextViewText(R.id.tv_compact_prayer_name, "صلاة $nextName")
                setTextViewText(R.id.tv_compact_prayer_time, nextTime)
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
                    setChronometerCountDown(R.id.chr_compact_countdown, true)
                }
                setChronometer(R.id.chr_compact_countdown, chronometerBase, null, targetEpochMs > nowMs)
                setOnClickPendingIntent(R.id.widget_compact_prayer_root, pendingIntent)
            }
            appWidgetManager.updateAppWidget(appWidgetId, views)
        }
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
