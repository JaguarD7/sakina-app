package com.sakina.app.sakina.widgets

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.graphics.Color
import android.net.Uri
import android.os.Build
import android.os.SystemClock
import android.widget.RemoteViews
import com.sakina.app.sakina.MainActivity
import com.sakina.app.sakina.R
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider

class AllPrayersScheduleWidgetProvider : HomeWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences
    ) {
        val city = widgetData.getString("city_name", "الرياض") ?: "الرياض"
        val hijri = widgetData.getString("hijri_date", "—") ?: "—"
        val fajr = widgetData.getString("fajr_time", "--:--") ?: "--:--"
        val dhuhr = widgetData.getString("dhuhr_time", "--:--") ?: "--:--"
        val asr = widgetData.getString("asr_time", "--:--") ?: "--:--"
        val maghrib = widgetData.getString("maghrib_time", "--:--") ?: "--:--"
        val isha = widgetData.getString("isha_time", "--:--") ?: "--:--"

        var nextName = widgetData.getString("next_prayer_name", "الصلاة القادمة") ?: "الصلاة القادمة"
        var nextIndex = readIntCompat(widgetData, "next_prayer_index", 0)
        var targetEpochMs = readLongCompat(widgetData, "next_prayer_epoch_ms", 0L)

        val csv = widgetData.getString("prayer_epochs_csv", null)
        val nowMs = System.currentTimeMillis()
        if (!csv.isNullOrBlank()) {
            val parsed = csv.split(",").mapNotNull { part ->
                val kv = part.split("|")
                if (kv.size == 2) {
                    val ep = kv[1].toLongOrNull()
                    if (ep != null) Pair(kv[0], ep) else null
                } else null
            }
            val idx = parsed.indexOfFirst { it.second > nowMs }
            if (idx >= 0) {
                nextIndex = idx
                nextName = parsed[idx].first
                targetEpochMs = parsed[idx].second
            }
        }

        val remainingMs = (targetEpochMs - nowMs).coerceAtLeast(0L)
        val chronometerBase = SystemClock.elapsedRealtime() + remainingMs

        val labelIds = intArrayOf(
            R.id.tv_all_fajr_lbl,
            R.id.tv_all_dhuhr_lbl,
            R.id.tv_all_asr_lbl,
            R.id.tv_all_maghrib_lbl,
            R.id.tv_all_isha_lbl
        )
        val timeIds = intArrayOf(
            R.id.tv_all_fajr_time,
            R.id.tv_all_dhuhr_time,
            R.id.tv_all_asr_time,
            R.id.tv_all_maghrib_time,
            R.id.tv_all_isha_time
        )
        val times = arrayOf(fajr, dhuhr, asr, maghrib, isha)

        val pendingIntent = HomeWidgetLaunchIntent.getActivity(
            context,
            MainActivity::class.java,
            Uri.parse("sakina://prayers")
        )

        val gold = Color.parseColor("#E3C982")
        val muted = Color.parseColor("#C9D4C9")
        val white = Color.parseColor("#FAF7F1")

        for (appWidgetId in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.widget_all_prayers).apply {
                setTextViewText(R.id.tv_all_city, city)
                setTextViewText(R.id.tv_all_hijri, hijri)
                setTextViewText(R.id.tv_all_next_label, "$nextName • ")
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
                    setChronometerCountDown(R.id.chr_all_countdown, true)
                }
                setChronometer(R.id.chr_all_countdown, chronometerBase, null, targetEpochMs > nowMs)

                for (i in 0 until 5) {
                    val isNext = i == nextIndex
                    setTextViewText(timeIds[i], times[i])
                    setTextColor(labelIds[i], if (isNext) gold else muted)
                    setTextColor(timeIds[i], if (isNext) gold else white)
                }
                setOnClickPendingIntent(R.id.widget_all_prayers_root, pendingIntent)
            }
            appWidgetManager.updateAppWidget(appWidgetId, views)
        }
    }

    private fun readIntCompat(prefs: SharedPreferences, key: String, default: Int): Int {
        return try {
            prefs.getInt(key, default)
        } catch (_: ClassCastException) {
            try {
                prefs.getLong(key, default.toLong()).toInt()
            } catch (_: Exception) {
                default
            }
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
