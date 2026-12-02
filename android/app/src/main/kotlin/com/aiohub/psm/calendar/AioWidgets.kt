package com.aiohub.psm.calendar

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.graphics.Color
import android.net.Uri
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider

/**
 * AIO Myanmar Calendar home widgets (home_widget 0.9.4).
 *
 * Data comes from WidgetService (Dart) via SharedPreferences:
 * today_myanmar, today_western, moon_phase, full_moon_in_days,
 * next_holiday, next_holiday_in_days, week_days ("d|d|d|d|d|d|d"),
 * today_weekday (Myanmar weekday), week_today_index (0-6, Monday-start),
 * next_holiday_date (western "25/12/2026"),
 * moon_phase_index (0=new, 1=waxing, 2=full, 3=waning),
 * widget_accent / widget_text / widget_muted / widget_highlight_bg
 * (ARGB ints from the current app theme).
 * Tap opens the matching page via the aio-calendar:// deep link.
 */
private object WidgetTheme {
    const val ACCENT = 0xFF8A6D1B.toInt()
    const val TEXT = 0xFF1B2430.toInt()
    const val MUTED = 0xFF4A5568.toInt()
    const val HIGHLIGHT = 0xFFD4AF37.toInt()

    fun accent(data: SharedPreferences) = data.getInt("widget_accent", ACCENT)
    fun text(data: SharedPreferences) = data.getInt("widget_text", TEXT)
    fun muted(data: SharedPreferences) = data.getInt("widget_muted", MUTED)
    fun highlight(data: SharedPreferences) = data.getInt("widget_highlight_bg", HIGHLIGHT)
}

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
            val accent = WidgetTheme.accent(widgetData)
            val text = WidgetTheme.text(widgetData)
            val muted = WidgetTheme.muted(widgetData)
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
                setTextViewText(
                    R.id.widget_today_weekday,
                    widgetData.getString("today_weekday", "") ?: "",
                )
                setTextColor(R.id.widget_today_day, text)
                setTextColor(R.id.widget_today_myanmar, text)
                setTextColor(R.id.widget_today_western, muted)
                setTextColor(R.id.widget_today_moon, accent)
                setTextColor(R.id.widget_clock, accent)
                setTextColor(R.id.widget_today_weekday, accent)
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
            val phaseIcon = when (widgetData.getInt("moon_phase_index", 3)) {
                0 -> R.drawable.moon_new
                1 -> R.drawable.moon_waxing
                2 -> R.drawable.moon_full
                else -> R.drawable.moon_waning
            }
            val accent = WidgetTheme.accent(widgetData)
            val text = WidgetTheme.text(widgetData)
            val muted = WidgetTheme.muted(widgetData)
            val views = RemoteViews(context.packageName, R.layout.aio_widget_moon).apply {
                setImageViewResource(R.id.widget_moon_icon, phaseIcon)
                setTextViewText(
                    R.id.widget_moon_phase,
                    widgetData.getString("moon_phase", "") ?: "",
                )
                setTextViewText(R.id.widget_moon_full_in, fullInText)
                setTextColor(R.id.widget_moon_label, accent)
                setTextColor(R.id.widget_moon_phase, text)
                setTextColor(R.id.widget_moon_full_in, muted)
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
            val todayIndex = widgetData.getInt("week_today_index", -1)
            val accent = WidgetTheme.accent(widgetData)
            val text = WidgetTheme.text(widgetData)
            val highlight = WidgetTheme.highlight(widgetData)
            val views = RemoteViews(context.packageName, R.layout.aio_widget_week).apply {
                for (i in ids.indices) {
                    setTextViewText(ids[i], days.getOrNull(i) ?: "")
                    // Highlight today; reset the other cells so a stale
                    // highlight never sticks after the week rolls over.
                    if (i == todayIndex) {
                        setInt(ids[i], "setBackgroundColor", highlight)
                        setTextColor(ids[i], text)
                    } else {
                        setInt(ids[i], "setBackgroundColor", Color.TRANSPARENT)
                        setTextColor(ids[i], text)
                    }
                }
                setTextColor(R.id.widget_week_title, accent)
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
            val accent = WidgetTheme.accent(widgetData)
            val text = WidgetTheme.text(widgetData)
            val muted = WidgetTheme.muted(widgetData)
            val views = RemoteViews(context.packageName, R.layout.aio_widget_countdown).apply {
                setTextViewText(
                    R.id.widget_countdown_days,
                    if (inDays < 0) "—" else "$inDays",
                )
                setTextViewText(
                    R.id.widget_countdown_holiday,
                    widgetData.getString("next_holiday", "") ?: "",
                )
                setTextViewText(
                    R.id.widget_countdown_date,
                    widgetData.getString("next_holiday_date", "") ?: "",
                )
                setTextColor(R.id.widget_countdown_label, accent)
                setTextColor(R.id.widget_countdown_days, text)
                setTextColor(R.id.widget_countdown_days_unit, muted)
                setTextColor(R.id.widget_countdown_holiday, text)
                setTextColor(R.id.widget_countdown_date, muted)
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
