package com.lovecat.app

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.view.View
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetPlugin
import es.antonborri.home_widget.HomeWidgetProvider
import org.json.JSONArray
import java.net.HttpURLConnection
import java.net.URL
import java.net.URLEncoder

class OrangeCatWidgetProvider : HomeWidgetProvider() {

    companion object {
        const val ACTION_REFRESH = "com.lovecat.app.ACTION_REFRESH_WIDGET"
        private const val SUPABASE_URL = "https://wjbwkznrgnnxnjpoklmt.supabase.co"
        private const val SUPABASE_PUBLISHABLE_KEY =
            "sb_publishable_qXgIhPeVEDahsgKwSSpuLQ_JGf82ieK"

        fun refreshAllCached(context: Context) {
            val appWidgetManager = AppWidgetManager.getInstance(context)
            val component = ComponentName(context, OrangeCatWidgetProvider::class.java)
            val appWidgetIds = appWidgetManager.getAppWidgetIds(component)
            if (appWidgetIds.isNotEmpty()) {
                val widgetData = HomeWidgetPlugin.getData(context)
                renderWidgets(context, appWidgetManager, appWidgetIds, widgetData)
            }
        }

        private fun renderWidgets(
            context: Context,
            appWidgetManager: AppWidgetManager,
            appWidgetIds: IntArray,
            widgetData: SharedPreferences,
        ) {
            val rawNote = widgetData.getString("note", null)?.trim()
            val note = if (rawNote.isNullOrEmpty()) "Tap to send a love note! 🍊" else rawNote

            val rawSender = widgetData.getString("sender", null)?.trim()
            val sender = if (rawSender.isNullOrEmpty()) "Orange Cat" else rawSender

            val mood = widgetData.getString("mood", "orange")?.trim()?.lowercase() ?: "orange"

            val openAppIntent = HomeWidgetLaunchIntent.getActivity(
                context,
                MainActivity::class.java,
            )

            val refreshIntent = Intent(context, OrangeCatWidgetProvider::class.java).apply {
                action = ACTION_REFRESH
            }
            val refreshPendingIntent = PendingIntent.getBroadcast(
                context,
                1001,
                refreshIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )

            appWidgetIds.forEach { widgetId ->
                val views = RemoteViews(context.packageName, R.layout.orange_cat_widget).apply {
                    setOnClickPendingIntent(R.id.widget_root, openAppIntent)
                    setOnClickPendingIntent(R.id.widget_refresh_btn, refreshPendingIntent)
                    setTextViewText(R.id.widget_note, note)
                    setTextViewText(R.id.widget_sender, "From $sender")

                    setViewVisibility(R.id.flipper_love, if (mood == "love") View.VISIBLE else View.GONE)
                    setViewVisibility(R.id.flipper_miss, if (mood == "miss") View.VISIBLE else View.GONE)
                    setViewVisibility(R.id.flipper_hug, if (mood == "hug") View.VISIBLE else View.GONE)
                    setViewVisibility(R.id.flipper_orange, if (mood == "orange") View.VISIBLE else View.GONE)
                    setViewVisibility(R.id.flipper_sleep, if (mood == "sleep") View.VISIBLE else View.GONE)
                }
                appWidgetManager.updateAppWidget(widgetId, views)
            }
        }
    }

    override fun onEnabled(context: Context) {
        super.onEnabled(context)
        val coupleCode = HomeWidgetPlugin.getData(context)
            .getString("couple_code", null)
            ?.trim()
            .orEmpty()
        if (coupleCode.length >= 3) {
            CoupleSyncService.start(context)
        }
    }

    override fun onDisabled(context: Context) {
        CoupleSyncService.stop(context)
        super.onDisabled(context)
    }

    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action == ACTION_REFRESH) {
            val appWidgetManager = AppWidgetManager.getInstance(context)
            val component = ComponentName(context, OrangeCatWidgetProvider::class.java)
            val appWidgetIds = appWidgetManager.getAppWidgetIds(component)
            if (appWidgetIds.isNotEmpty()) {
                val widgetData = HomeWidgetPlugin.getData(context)
                renderWidgets(context, appWidgetManager, appWidgetIds, widgetData)
                fetchLatestFromSupabaseAsync(context, appWidgetManager, appWidgetIds, widgetData)
            }
            CoupleSyncService.start(context)
            return
        }
        super.onReceive(context, intent)
    }

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        renderWidgets(context, appWidgetManager, appWidgetIds, widgetData)
        fetchLatestFromSupabaseAsync(context, appWidgetManager, appWidgetIds, widgetData)
        val coupleCode = widgetData.getString("couple_code", null)?.trim().orEmpty()
        if (coupleCode.length >= 3) {
            CoupleSyncService.start(context)
        }
    }

    private fun fetchLatestFromSupabaseAsync(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        val coupleCode = widgetData.getString("couple_code", null)?.trim().orEmpty()
        if (coupleCode.length < 3) return

        val pendingResult = goAsync()
        Thread {
            var connection: HttpURLConnection? = null
            try {
                val encodedCode = URLEncoder.encode(coupleCode, "UTF-8")
                val url = URL(
                    "$SUPABASE_URL/rest/v1/couples?code=eq.$encodedCode&select=note,sender,mood,updated_at",
                )
                connection = (url.openConnection() as HttpURLConnection).apply {
                    requestMethod = "GET"
                    connectTimeout = 6000
                    readTimeout = 6000
                    setRequestProperty("apikey", SUPABASE_PUBLISHABLE_KEY)
                    setRequestProperty("Accept", "application/json")
                }

                if (connection.responseCode in 200..299) {
                    val body = connection.inputStream.bufferedReader().use { it.readText() }
                    val rows = JSONArray(body)
                    if (rows.length() > 0) {
                        val row = rows.getJSONObject(0)
                        val note = row.optString("note", "").trim()
                        val sender = row.optString("sender", "").trim()
                        val mood = row.optString("mood", "orange").trim().lowercase()
                        val updatedAt = row.optString("updated_at", "").trim()

                        if (note.isNotEmpty() && sender.isNotEmpty()) {
                            widgetData.edit()
                                .putString("note", note)
                                .putString("sender", sender)
                                .putString("mood", mood)
                                .putString("updated_at", updatedAt)
                                .apply()
                            renderWidgets(context, appWidgetManager, appWidgetIds, widgetData)
                        }
                    }
                }
            } catch (_: Exception) {
                // Keep showing cached note when offline or unreachable.
            } finally {
                connection?.disconnect()
                pendingResult?.finish()
            }
        }.start()
    }
}
