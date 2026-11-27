package com.loveslip.love_slip

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.net.Uri
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider

class LoveSlipWidgetProvider : HomeWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences
    ) {
        appWidgetIds.forEach { widgetId ->
            val views = RemoteViews(context.packageName, R.layout.love_slip_widget).apply {
                val partner = widgetData.getString("partnerName", "等待另一半") ?: "等待另一半"
                val moodEmoji = widgetData.getString("moodEmoji", "💌") ?: "💌"
                val preview = widgetData.getString("letterPreview", "打开 App 写一封信")
                    ?: "打开 App 写一封信"
                val days = widgetData.getInt("daysTogether", 0)

                setTextViewText(R.id.widget_partner, "$moodEmoji  $partner")
                setTextViewText(R.id.widget_days, "D$days")
                setTextViewText(R.id.widget_preview, preview)

                val pending = HomeWidgetLaunchIntent.getActivity(
                    context,
                    MainActivity::class.java,
                    Uri.parse("loveslip://home")
                )
                setOnClickPendingIntent(R.id.widget_root, pending)
            }
            appWidgetManager.updateAppWidget(widgetId, views)
        }
    }
}
