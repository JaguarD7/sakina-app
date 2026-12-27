package com.sakina.app.sakina.widgets

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.net.Uri
import android.widget.RemoteViews
import com.sakina.app.sakina.MainActivity
import com.sakina.app.sakina.R
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetPlugin
import es.antonborri.home_widget.HomeWidgetProvider

class AthkarProgressWidgetProvider : HomeWidgetProvider() {

    companion object {
        const val ACTION_INCREMENT_TASBIH = "com.sakina.app.ACTION_INCREMENT_TASBIH"
    }

    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        if (intent.action == ACTION_INCREMENT_TASBIH) {
            val prefs = HomeWidgetPlugin.getData(context)
            val current = readIntCompat(prefs, "tasbih_count", 0)
            prefs.edit().putInt("tasbih_count", current + 1).apply()

            val manager = AppWidgetManager.getInstance(context)
            val ids = manager.getAppWidgetIds(
                ComponentName(context, AthkarProgressWidgetProvider::class.java)
            )
            if (ids.isNotEmpty()) {
                onUpdate(context, manager, ids, prefs)
            }
        }
    }

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences
    ) {
        val percent = readIntCompat(widgetData, "athkar_percent", 0).coerceIn(0, 100)
        val summary = widgetData.getString("athkar_summary", "ورد اليوم: ٠٪") ?: "ورد اليوم: ٠٪"
        val tasbihCount = readIntCompat(widgetData, "tasbih_count", 0)
        val tasbihTarget = readIntCompat(widgetData, "tasbih_target", 33)

        val openAppIntent = HomeWidgetLaunchIntent.getActivity(
            context,
            MainActivity::class.java,
            Uri.parse("sakina://athkar")
        )

        val incIntent = Intent(context, AthkarProgressWidgetProvider::class.java).apply {
            action = ACTION_INCREMENT_TASBIH
        }
        val incPendingIntent = PendingIntent.getBroadcast(
            context,
            401,
            incIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val countLabel = if (tasbihTarget > 0) {
            "${toArabicDigits(tasbihCount.toString())} / ${toArabicDigits(tasbihTarget.toString())}"
        } else {
            toArabicDigits(tasbihCount.toString())
        }

        for (appWidgetId in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.widget_athkar_progress).apply {
                setTextViewText(R.id.tv_athkar_summary, summary)
                setProgressBar(R.id.pb_athkar_progress, 100, percent, false)
                setTextViewText(R.id.tv_tasbih_count, countLabel)
                setOnClickPendingIntent(R.id.widget_athkar_root, openAppIntent)
                setOnClickPendingIntent(R.id.btn_tasbih_inc, incPendingIntent)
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

    private fun toArabicDigits(input: String): String {
        val arabic = charArrayOf('٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩')
        return buildString {
            for (ch in input) {
                if (ch in '0'..'9') append(arabic[ch - '0']) else append(ch)
            }
        }
    }
}
