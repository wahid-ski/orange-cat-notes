package com.lovecat.app

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.os.PowerManager
import androidx.core.app.NotificationCompat
import es.antonborri.home_widget.HomeWidgetPlugin
import org.json.JSONArray
import java.net.HttpURLConnection
import java.net.URL
import java.net.URLEncoder
import java.util.concurrent.Executors
import java.util.concurrent.atomic.AtomicBoolean

/**
 * Keeps the Android home-screen widget synced with Supabase in real time
 * even when the Flutter app is closed or swiped away.
 *
 * Battery-friendly strategy:
 * - While the screen is ON: checks Supabase every 4 seconds (~180 bytes).
 * - When the screen turns OFF: pauses polling immediately.
 * - On SCREEN_ON / USER_PRESENT: fetches instantly so the latest note is
 *   already showing as soon as the phone wakes up.
 */
class CoupleSyncService : Service() {

    companion object {
        private const val CHANNEL_ID = "orange_cat_live_sync"
        private const val NOTIFICATION_ID = 4201
        private const val POLL_INTERVAL_MS = 4000L

        const val ACTION_START_SYNC = "com.lovecat.app.ACTION_START_SYNC"
        const val ACTION_STOP_SYNC = "com.lovecat.app.ACTION_STOP_SYNC"

        private const val SUPABASE_URL = "https://wjbwkznrgnnxnjpoklmt.supabase.co"
        private const val SUPABASE_PUBLISHABLE_KEY =
            "sb_publishable_qXgIhPeVEDahsgKwSSpuLQ_JGf82ieK"

        fun start(context: Context) {
            val intent = Intent(context, CoupleSyncService::class.java).apply {
                action = ACTION_START_SYNC
            }
            try {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                    context.startForegroundService(intent)
                } else {
                    context.startService(intent)
                }
            } catch (_: Exception) {
                // Ignore background FGS launch restrictions on older/OEM ROMs.
            }
        }

        fun stop(context: Context) {
            val intent = Intent(context, CoupleSyncService::class.java).apply {
                action = ACTION_STOP_SYNC
            }
            try {
                context.stopService(intent)
            } catch (_: Exception) {
                // Ignore if not running.
            }
        }
    }

    private val mainHandler = Handler(Looper.getMainLooper())
    private val networkExecutor = Executors.newSingleThreadExecutor()
    private val fetchInFlight = AtomicBoolean(false)
    @Volatile
    private var isScreenInteractive = true
    @Volatile
    private var isPollingActive = false

    private val pollRunnable = object : Runnable {
        override fun run() {
            if (!isPollingActive || !isScreenInteractive) return
            fetchLatestNoteAsync()
            mainHandler.postDelayed(this, POLL_INTERVAL_MS)
        }
    }

    private val screenReceiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context?, intent: Intent?) {
            when (intent?.action) {
                Intent.ACTION_SCREEN_ON, Intent.ACTION_USER_PRESENT -> {
                    isScreenInteractive = true
                    startPollingLoop(immediate = true)
                }
                Intent.ACTION_SCREEN_OFF -> {
                    isScreenInteractive = false
                    stopPollingLoop()
                }
            }
        }
    }

    override fun onCreate() {
        super.onCreate()
        createNotificationChannel()
        val pm = getSystemService(Context.POWER_SERVICE) as? PowerManager
        isScreenInteractive = pm?.isInteractive ?: true

        val filter = IntentFilter().apply {
            addAction(Intent.ACTION_SCREEN_ON)
            addAction(Intent.ACTION_SCREEN_OFF)
            addAction(Intent.ACTION_USER_PRESENT)
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            registerReceiver(screenReceiver, filter, Context.RECEIVER_NOT_EXPORTED)
        } else {
            registerReceiver(screenReceiver, filter)
        }
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent?.action == ACTION_STOP_SYNC) {
            stopPollingLoop()
            stopSelf()
            return START_NOT_STICKY
        }

        val notification = buildSilentNotification()
        try {
            startForeground(NOTIFICATION_ID, notification)
        } catch (_: Exception) {
            stopSelf()
            return START_NOT_STICKY
        }

        val coupleCode = HomeWidgetPlugin.getData(this)
            .getString("couple_code", null)
            ?.trim()
            .orEmpty()
        if (coupleCode.length < 3) {
            stopPollingLoop()
            stopSelf()
            return START_NOT_STICKY
        }

        isPollingActive = true
        if (isScreenInteractive) {
            startPollingLoop(immediate = true)
        } else {
            // Do one check on startup even if screen is off.
            fetchLatestNoteAsync()
        }
        return START_STICKY
    }

    override fun onDestroy() {
        stopPollingLoop()
        isPollingActive = false
        try {
            unregisterReceiver(screenReceiver)
        } catch (_: Exception) {
            // Receiver may not be registered.
        }
        networkExecutor.shutdownNow()
        super.onDestroy()
    }

    override fun onBind(intent: Intent?): IBinder? = null

    private fun startPollingLoop(immediate: Boolean) {
        mainHandler.removeCallbacks(pollRunnable)
        if (!isPollingActive) return
        if (immediate) {
            mainHandler.post(pollRunnable)
        } else {
            mainHandler.postDelayed(pollRunnable, POLL_INTERVAL_MS)
        }
    }

    private fun stopPollingLoop() {
        mainHandler.removeCallbacks(pollRunnable)
    }

    private fun fetchLatestNoteAsync() {
        if (!fetchInFlight.compareAndSet(false, true)) return
        val appContext = applicationContext
        networkExecutor.execute {
            var connection: HttpURLConnection? = null
            try {
                val widgetData = HomeWidgetPlugin.getData(appContext)
                val coupleCode = widgetData.getString("couple_code", null)?.trim().orEmpty()
                if (coupleCode.length < 3) return@execute

                val encodedCode = URLEncoder.encode(coupleCode, "UTF-8")
                val url = URL(
                    "$SUPABASE_URL/rest/v1/couples?code=eq.$encodedCode&select=note,sender,mood,updated_at",
                )
                connection = (url.openConnection() as HttpURLConnection).apply {
                    requestMethod = "GET"
                    connectTimeout = 5000
                    readTimeout = 5000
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
                            val prevNote = widgetData.getString("note", null)
                            val prevSender = widgetData.getString("sender", null)
                            val prevMood = widgetData.getString("mood", null)
                            val prevUpdatedAt = widgetData.getString("updated_at", null)

                            val changed = note != prevNote ||
                                sender != prevSender ||
                                mood != prevMood ||
                                (updatedAt.isNotEmpty() && updatedAt != prevUpdatedAt)

                            if (changed) {
                                widgetData.edit()
                                    .putString("note", note)
                                    .putString("sender", sender)
                                    .putString("mood", mood)
                                    .putString("updated_at", updatedAt)
                                    .apply()
                                OrangeCatWidgetProvider.refreshAllCached(appContext)
                            }
                        }
                    }
                }
            } catch (_: Exception) {
                // Keep trying silently on next cycle.
            } finally {
                connection?.disconnect()
                fetchInFlight.set(false)
            }
        }
    }

    private fun createNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                CHANNEL_ID,
                "Orange Cat Live Sync",
                NotificationManager.IMPORTANCE_MIN,
            ).apply {
                description = "Keeps your shared love-note widget updated in real time."
                setShowBadge(false)
                enableLights(false)
                enableVibration(false)
                setSound(null, null)
            }
            val manager = getSystemService(NotificationManager::class.java)
            manager?.createNotificationChannel(channel)
        }
    }

    private fun buildSilentNotification(): Notification {
        val openIntent = Intent(this, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        val pendingIntent = PendingIntent.getActivity(
            this,
            0,
            openIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )

        return NotificationCompat.Builder(this, CHANNEL_ID)
            .setSmallIcon(R.mipmap.ic_launcher)
            .setContentTitle("Orange Cat Notes")
            .setContentText("Live widget sync is active 🧡")
            .setPriority(NotificationCompat.PRIORITY_MIN)
            .setCategory(NotificationCompat.CATEGORY_SERVICE)
            .setOngoing(true)
            .setSilent(true)
            .setContentIntent(pendingIntent)
            .build()
    }
}
