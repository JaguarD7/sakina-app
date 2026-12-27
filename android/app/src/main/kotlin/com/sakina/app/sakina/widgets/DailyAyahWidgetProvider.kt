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

class DailyAyahWidgetProvider : HomeWidgetProvider() {

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences
    ) {
        val ayahText = widgetData.getString(
            "daily_ayah_text",
            "أَلَا بِذِكْرِ ٱللَّهِ تَطْمَئِنُّ ٱلْقُلُوبُ"
        ) ?: "أَلَا بِذِكْرِ ٱللَّهِ تَطْمَئِنُّ ٱلْقُلُوبُ"
        val ayahRef = widgetData.getString("daily_ayah_ref", "الرعد • آية ٢٨") ?: "الرعد • آية ٢٨"
        val surah = readIntCompat(widgetData, "daily_ayah_surah", 13)
        val ayah = readIntCompat(widgetData, "daily_ayah_number", 28)

        val deepLink = Uri.parse("sakina://ayah?surah=$surah&ayah=$ayah")
        val pendingIntent = HomeWidgetLaunchIntent.getActivity(
            context,
            MainActivity::class.java,
            deepLink
        )

        for (appWidgetId in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.widget_daily_ayah).apply {
                setTextViewText(R.id.tv_daily_ayah_text, "﴿ $ayahText ﴾")
                setTextViewText(R.id.tv_daily_ayah_ref, ayahRef)
                setOnClickPendingIntent(R.id.widget_daily_ayah_root, pendingIntent)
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
}
