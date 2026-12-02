package com.aiohub.psm.calendar

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.net.Uri
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider

/**
 * AIO Myanmar Calendar home widgets (home_widget 0.9.4).
 *
 * Data comes from WidgetService (Dart) via SharedPreferences:
 * today_myanmar, today_western, moon_phase, full_moon_in_days,
 * next_holiday, next_holiday_in_days, week_days ("d|d|d|d|d|d|d").
 * Tap opens the matching page via the aio-calendar:// deep link.
 */
class AioTodayWidget : HomeWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        for (appWidgetId in appWidgetIds) {
            val western = widgetData.getString("today_western", "") ?: ""
            val dayNumber = western.split("/").firstOrNull() ?: ""
            val views = RemoteViews(context.packageName, R.layout.aio_widget_today).apply {
                setTextViewText(R.id.widget_today_day, dayNumber)
                setTextViewText(
                    R.id.widget_today_myanmar,
                    widgetData.getString("today_myanmar", "") ?: "",
                )
                setTextViewText(R.id.widget_today_western, western)
                setTextViewText(
                    R.id.widget_today_moon,
                    widgetData.getString("moon_phase", "") ?: "",
                )
                val intent = HomeWidgetLaunchIntent.getActivity(
                    context,
                    MainActivity::class.java,
                    Uri.parse("aio-calendar:///today"),
                )
                setOnClickPendingIntent(R.id.widget_root, intent)
            }
            appWidgetManager.updateAppWidget(appWidgetId, views)
        }
    }
}

class AioMoonWidget : HomeWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        for (appWidgetId in appWidgetIds) {
            val inDays = widgetData.getInt("full_moon_in_days", -1)
            val fullInText = when {
                inDays < 0 -> ""
                inDays == 0 -> "ဒီနေ့ လပြည့်နေ့"
                else -> "လပြည့်နေ့အထိ $inDays ရက်"
            }
            val views = RemoteViews(context.packageName, R.layout.aio_widget_moon).apply {
                setTextViewText(
                    R.id.widget_moon_phase,
                    widgetData.getString("moon_phase", "") ?: "",
                )
                setTextViewText(R.id.widget_moon_full_in, fullInText)
                val intent = HomeWidgetLaunchIntent.getActivity(
                    context,
                    MainActivity::class.java,
                    Uri.parse("aio-calendar:///moon"),
                )
                setOnClickPendingIntent(R.id.widget_root, intent)
            }
            appWidgetManager.updateAppWidget(appWidgetId, views)
        }
    }
}

class AioWeekWidget : HomeWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        for (appWidgetId in appWidgetIds) {
            val days = (widgetData.getString("week_days", "") ?: "").split("|")
            val ids = intArrayOf(
                R.id.widget_week_d1,
                R.id.widget_week_d2,
                R.id.widget_week_d3,
                R.id.widget_week_d4,
                R.id.widget_week_d5,
                R.id.widget_week_d6,
                R.id.widget_week_d7,
            )
            val views = RemoteViews(context.packageName, R.layout.aio_widget_week).apply {
                for (i in ids.indices) {
                    setTextViewText(ids[i], days.getOrNull(i) ?: "")
                }
                val intent = HomeWidgetLaunchIntent.getActivity(
                    context,
                    MainActivity::class.java,
                    Uri.parse("aio-calendar:///views"),
                )
                setOnClickPendingIntent(R.id.widget_root, intent)
            }
            appWidgetManager.updateAppWidget(appWidgetId, views)
        }
    }
}

class AioCountdownWidget : HomeWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        for (appWidgetId in appWidgetIds) {
            val inDays = widgetData.getInt("next_holiday_in_days", -1)
            val views = RemoteViews(context.packageName, R.layout.aio_widget_countdown).apply {
                setTextViewText(
                    R.id.widget_countdown_days,
                    if (inDays < 0) "—" else "$inDays",
                )
                setTextViewText(
                    R.id.widget_countdown_holiday,
                    widgetData.getString("next_holiday", "") ?: "",
                )
                val intent = HomeWidgetLaunchIntent.getActivity(
                    context,
                    MainActivity::class.java,
                    Uri.parse("aio-calendar:///holidays"),
                )
                setOnClickPendingIntent(R.id.widget_root, intent)
            }
            appWidgetManager.updateAppWidget(appWidgetId, views)
        }
    }
}
