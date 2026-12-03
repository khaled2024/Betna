package com.home.home_helper

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider

class HomeGlanceWidgetProvider : HomeWidgetProvider() {
  override fun onUpdate(
    context: Context,
    appWidgetManager: AppWidgetManager,
    appWidgetIds: IntArray,
    widgetData: SharedPreferences,
  ) {
    appWidgetIds.forEach { widgetId ->
      val views = RemoteViews(context.packageName, R.layout.home_glance_widget).apply {
        val openApp = HomeWidgetLaunchIntent.getActivity(context, MainActivity::class.java)
        setOnClickPendingIntent(R.id.widget_root, openApp)

        setTextViewText(
          R.id.widget_budget_title,
          widgetData.getString("widget_budget_title", null) ?: context.getString(R.string.widget_budget_title),
        )
        setTextViewText(
          R.id.widget_budget_value,
          widgetData.getString("widget_budget_value", null) ?: "—",
        )
        setTextViewText(
          R.id.widget_budget_hint,
          widgetData.getString("widget_budget_hint", null) ?: "",
        )
        setTextViewText(
          R.id.widget_meds_title,
          widgetData.getString("widget_meds_title", null) ?: context.getString(R.string.widget_meds_title),
        )
        setTextViewText(
          R.id.widget_meds_value,
          widgetData.getString("widget_meds_value", null) ?: "—",
        )
        setTextViewText(
          R.id.widget_meds_hint,
          widgetData.getString("widget_meds_hint", null) ?: "",
        )
        val updated = widgetData.getString("widget_updated_at", null)
        setTextViewText(
          R.id.widget_updated,
          if (updated.isNullOrBlank()) {
            context.getString(R.string.widget_open_app)
          } else {
            context.getString(R.string.widget_updated, updated)
          },
        )
      }
      appWidgetManager.updateAppWidget(widgetId, views)
    }
  }
}
