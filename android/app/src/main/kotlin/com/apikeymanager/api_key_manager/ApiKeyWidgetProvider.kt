package com.apikeymanager.api_key_manager

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.net.Uri
import android.view.View
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider

class ApiKeyWidgetProvider : HomeWidgetProvider() {

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences
    ) {
        for (appWidgetId in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.api_key_widget)

            val isLocked = widgetData.getBoolean("is_locked", true)
            val statusText = widgetData.getString("status_text", if (isLocked) "Vault Locked" else "Quick Access") ?: "Vault Locked"
            val keyCount = widgetData.getInt("key_count", 0)

            views.setTextViewText(R.id.widget_status_text, statusText)

            // Main click launches app
            val openAppIntent = HomeWidgetLaunchIntent.getActivity(
                context,
                MainActivity::class.java,
                Uri.parse("apikeysaver://open")
            )
            views.setOnClickPendingIntent(R.id.widget_root, openAppIntent)
            views.setOnClickPendingIntent(R.id.widget_locked_container, openAppIntent)

            if (isLocked) {
                views.setViewVisibility(R.id.widget_locked_container, View.VISIBLE)
                views.setViewVisibility(R.id.widget_unlocked_container, View.GONE)
            } else {
                views.setViewVisibility(R.id.widget_locked_container, View.GONE)
                views.setViewVisibility(R.id.widget_unlocked_container, View.VISIBLE)

                if (keyCount <= 0) {
                    views.setViewVisibility(R.id.widget_empty_text, View.VISIBLE)
                    views.setViewVisibility(R.id.widget_item_1, View.GONE)
                    views.setViewVisibility(R.id.widget_item_2, View.GONE)
                    views.setViewVisibility(R.id.widget_item_3, View.GONE)
                } else {
                    views.setViewVisibility(R.id.widget_empty_text, View.GONE)

                    // Bind Item 1
                    if (keyCount >= 1) {
                        bindKeyItem(context, views, widgetData, 0, R.id.widget_item_1, R.id.widget_key_1_name, R.id.widget_key_1_service, R.id.widget_key_1_masked, R.id.widget_key_1_copy)
                    } else {
                        views.setViewVisibility(R.id.widget_item_1, View.GONE)
                    }

                    // Bind Item 2
                    if (keyCount >= 2) {
                        bindKeyItem(context, views, widgetData, 1, R.id.widget_item_2, R.id.widget_key_2_name, R.id.widget_key_2_service, R.id.widget_key_2_masked, R.id.widget_key_2_copy)
                    } else {
                        views.setViewVisibility(R.id.widget_item_2, View.GONE)
                    }

                    // Bind Item 3
                    if (keyCount >= 3) {
                        bindKeyItem(context, views, widgetData, 2, R.id.widget_item_3, R.id.widget_key_3_name, R.id.widget_key_3_service, R.id.widget_key_3_masked, R.id.widget_key_3_copy)
                    } else {
                        views.setViewVisibility(R.id.widget_item_3, View.GONE)
                    }
                }
            }

            appWidgetManager.updateAppWidget(appWidgetId, views)
        }
    }

    private fun bindKeyItem(
        context: Context,
        views: RemoteViews,
        widgetData: SharedPreferences,
        index: Int,
        containerId: Int,
        nameId: Int,
        serviceId: Int,
        maskedId: Int,
        copyId: Int
    ) {
        val keyId = widgetData.getString("key_${index}_id", "") ?: ""
        val name = widgetData.getString("key_${index}_name", "API Key") ?: "API Key"
        val service = widgetData.getString("key_${index}_service", "") ?: ""
        val masked = widgetData.getString("key_${index}_masked", "••••••••") ?: "••••••••"

        views.setViewVisibility(containerId, View.VISIBLE)
        views.setTextViewText(nameId, name)
        views.setTextViewText(serviceId, service)
        views.setTextViewText(maskedId, masked)

        val copyIntent = HomeWidgetLaunchIntent.getActivity(
            context,
            MainActivity::class.java,
            Uri.parse("apikeysaver://copy?id=$keyId")
        )
        views.setOnClickPendingIntent(copyId, copyIntent)
        views.setOnClickPendingIntent(containerId, copyIntent)
    }
}
