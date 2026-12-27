package com.sakina.app.sakina.widgets

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.net.Uri
import android.widget.RemoteViews
import com.sakina.app.sakina.MainActivity
import com.sakina.app.sakina.R
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

class NextPrayerWidgetProvider : HomeWidgetProvider() {

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences
    ) {
        val hijri = widgetData.getString("hijri_date", "—") ?: "—"
        val gregorian = widgetData.getString("gregorian_date", "") ?: ""
        val city = widgetData.getString("city_name", "الرياض") ?: "الرياض"

        var nextName = widgetData.getString("next_prayer_name", "الصلاة القادمة") ?: "الصلاة القادمة"
        var nextTime = widgetData.getString("next_prayer_time", "--:--") ?: "--:--"
        var countdownText = widgetData.getString("countdown_text", "اضغط لعرض المواقيت") ?: ""
        var progress = readIntCompat(widgetData, "prayer_progress", 0)
        var nextIndex = readIntCompat(widgetData, "next_prayer_index", 0)

        // Recalculate live remaining time directly from saved epoch timestamps so the
        // widget stays accurate offline and between app launches.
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
            if (parsed.isNotEmpty()) {
                var chosenIdx = parsed.indexOfFirst { it.second > nowMs }
                if (chosenIdx >= 0) {
                    val target = parsed[chosenIdx]
                    val prevMs = if (chosenIdx > 0) parsed[chosenIdx - 1].second else target.second - 6 * 3600_000L
                    nextName = target.first
                    nextTime = SimpleDateFormat("hh:mm a", Locale("ar")).format(Date(target.second))
                        .replace("AM", "ص").replace("PM", "م")
                    val remainingMin = ((target.second - nowMs) / 60_000L).coerceAtLeast(0)
                    countdownText = formatArabicRemaining(remainingMin, nextName)
                    val span = (target.second - prevMs).coerceAtLeast(1L)
                    progress = (((nowMs - prevMs) * 100L) / span).toInt().coerceIn(0, 100)
                    nextIndex = chosenIdx
                }
            }
        }

        val fajr = widgetData.getString("fajr_time", "--:--") ?: "--:--"
        val dhuhr = widgetData.getString("dhuhr_time", "--:--") ?: "--:--"
        val asr = widgetData.getString("asr_time", "--:--") ?: "--:--"
        val maghrib = widgetData.getString("maghrib_time", "--:--") ?: "--:--"
        val isha = widgetData.getString("isha_time", "--:--") ?: "--:--"

        val dotIds = intArrayOf(
            R.id.dot_fajr,
            R.id.dot_dhuhr,
            R.id.dot_asr,
            R.id.dot_maghrib,
            R.id.dot_isha
        )

        val pendingIntent = HomeWidgetLaunchIntent.getActivity(
            context,
            MainActivity::class.java,
            Uri.parse("sakina://prayers")
        )

        for (appWidgetId in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.widget_next_prayer).apply {
                setTextViewText(R.id.tv_hijri_date, hijri)
                setTextViewText(R.id.tv_gregorian_date, gregorian)
                setTextViewText(R.id.tv_city, city)
                setTextViewText(R.id.tv_next_prayer, "$nextName • $nextTime")
                setTextViewText(R.id.tv_countdown, countdownText)
                setProgressBar(R.id.pb_prayer_progress, 100, progress, false)

                setTextViewText(R.id.tv_fajr_time, fajr)
                setTextViewText(R.id.tv_dhuhr_time, dhuhr)
                setTextViewText(R.id.tv_asr_time, asr)
                setTextViewText(R.id.tv_maghrib_time, maghrib)
                setTextViewText(R.id.tv_isha_time, isha)

                for (i in dotIds.indices) {
                    setImageViewResource(
                        dotIds[i],
                        if (i == nextIndex) R.drawable.widget_dot_active else R.drawable.widget_dot_inactive
                    )
                }

                setOnClickPendingIntent(R.id.widget_next_prayer_root, pendingIntent)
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

    private fun formatArabicRemaining(minutes: Long, prayerName: String): String {
        val h = minutes / 60
        val m = minutes % 60
        val body = when {
            h == 0L && m == 0L -> "حان الوقت"
            h == 0L -> "${toArabicDigits(m.toString())} دقيقة"
            m == 0L -> "${toArabicDigits(h.toString())} ساعة"
            else -> "${toArabicDigits(h.toString())} س و${toArabicDigits(m.toString())} د"
        }
        return if (h == 0L && m == 0L) "حان موعد صلاة $prayerName" else "باقي $body على صلاة $prayerName"
    }

    private fun toArabicDigits(input: String): String {
        val arabic = charArrayOf('٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩')
        return buildString {
            for (ch in input) {
                if (ch in '0'..'9') append(arabic[ch - '0']) else append(ch)
            }
        }
    }
}
