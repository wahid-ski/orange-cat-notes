package com.lovecat.app

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider

class OrangeCatWidgetProvider : HomeWidgetProvider() {

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        val rawNote = widgetData.getString("note", null)?.trim()
        val note = if (rawNote.isNullOrEmpty()) "Tap to send a love note! 🍊" else rawNote

        val rawSender = widgetData.getString("sender", null)?.trim()
        val sender = if (rawSender.isNullOrEmpty()) "Orange Cat" else rawSender

        val mood = widgetData.getString("mood", "love")?.trim()?.lowercase() ?: "love"
        val moodDrawable = when (mood) {
            "miss" -> R.drawable.cat_miss
            "hug" -> R.drawable.cat_hug
            "orange" -> R.drawable.cat_orange
            "sleep" -> R.drawable.cat_sleep
            else -> R.drawable.cat_love
        }

        val pendingIntent = HomeWidgetLaunchIntent.getActivity(
            context,
            MainActivity::class.java,
        )

        appWidgetIds.forEach { widgetId ->
            val views = RemoteViews(context.packageName, R.layout.orange_cat_widget).apply {
                setOnClickPendingIntent(R.id.widget_root, pendingIntent)
                setTextViewText(R.id.widget_note, note)
                setTextViewText(R.id.widget_sender, "From $sender")
                setImageViewResource(R.id.widget_cat_image, moodDrawable)
                setContentDescription(R.id.widget_cat_image, "Orange cat mood: $mood")
            }
            appWidgetManager.updateAppWidget(widgetId, views)
        }
    }
}
