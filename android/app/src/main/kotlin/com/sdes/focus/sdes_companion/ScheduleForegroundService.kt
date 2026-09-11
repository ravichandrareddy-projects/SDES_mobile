package com.sdes.focus.sdes_companion

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.IBinder
import android.util.Log

/**
 * ScheduleForegroundService — lightweight headless service that:
 *  1. Engages BlockerService state (works even if Flutter UI is dead).
 *  2. Posts a persistent "Focus session active" notification.
 *  3. Does NOT cold-launch the Flutter app or wake the screen.
 *  4. The notification tap opens MainActivity — user's choice to open the app.
 *
 * This replaces the previous startActivity() call in ScheduleReceiver which
 * was responsible for keeping the screen on from 1:30 AM to 10 AM.
 */
class ScheduleForegroundService : Service() {

    companion object {
        const val CHANNEL_ID = "sdes_focus_session"
        const val NOTIF_ID = 8888

        const val EXTRA_BLOCK_ID = "block_id"
        const val EXTRA_TITLE = "block_title"
        const val EXTRA_APPS = "block_apps"

        fun start(ctx: Context, blockId: String, title: String, apps: ArrayList<String>) {
            val intent = Intent(ctx, ScheduleForegroundService::class.java).apply {
                putExtra(EXTRA_BLOCK_ID, blockId)
                putExtra(EXTRA_TITLE, title)
                putStringArrayListExtra(EXTRA_APPS, apps)
            }
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                ctx.startForegroundService(intent)
            } else {
                ctx.startService(intent)
            }
        }

        fun stop(ctx: Context) {
            ctx.stopService(Intent(ctx, ScheduleForegroundService::class.java))
        }
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val blockId = intent?.getStringExtra(EXTRA_BLOCK_ID) ?: ""
        val title   = intent?.getStringExtra(EXTRA_TITLE) ?: "Focus Session"
        val apps    = intent?.getStringArrayListExtra(EXTRA_APPS)?.toList() ?: emptyList()

        Log.d("ScheduleForegroundService", "Starting: '$title' blocking ${apps.size} apps")

        // Engage blocking state — persisted to SharedPreferences so it survives process death
        BlockerService.engage(this, apps)

        // Must call startForeground() within 5 seconds of onStartCommand on Android 8+
        startForeground(NOTIF_ID, buildNotification(title, apps.size))

        // Service stays running until explicitly stopped (session ends)
        return START_STICKY
    }

    override fun onDestroy() {
        super.onDestroy()
        // When service is stopped (e.g. focus session ends), disengage blocking
        BlockerService.disengage(this)
        Log.d("ScheduleForegroundService", "Destroyed — blocking disengaged")
    }

    private fun buildNotification(title: String, appCount: Int): Notification {
        createChannel()

        // Tap notification → open SDES app
        val tapIntent = Intent(this, MainActivity::class.java).apply {
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP)
            putExtra("from_focus_notification", true)
        }
        val pendingFlags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M)
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        else PendingIntent.FLAG_UPDATE_CURRENT

        val tapPending = PendingIntent.getActivity(this, 0, tapIntent, pendingFlags)

        val bodyText = if (appCount > 0)
            "Blocking $appCount app${if (appCount == 1) "" else "s"}. Stay locked in! 💪"
        else
            "Focus session running. Stay disciplined."

        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(this, CHANNEL_ID)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(this)
        }

        return builder
            .setContentTitle("🛡 SDES: $title")
            .setContentText(bodyText)
            .setSmallIcon(android.R.drawable.ic_lock_idle_alarm)
            .setContentIntent(tapPending)
            .setOngoing(true) // cannot be swiped away while session is active
            .setCategory(Notification.CATEGORY_SERVICE)
            .also {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                    it.setForegroundServiceBehavior(Notification.FOREGROUND_SERVICE_IMMEDIATE)
                }
            }
            .build()
    }

    private fun createChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            if (nm.getNotificationChannel(CHANNEL_ID) == null) {
                val ch = NotificationChannel(
                    CHANNEL_ID,
                    "SDES Focus Session",
                    NotificationManager.IMPORTANCE_LOW  // low = no sound, but persistent
                ).apply {
                    description = "Persistent notification shown during active focus sessions"
                    setShowBadge(false)
                }
                nm.createNotificationChannel(ch)
            }
        }
    }
}
