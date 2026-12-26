package com.sdes.focus.sdes_companion

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.os.Build

internal object FocusNotifications {
    private const val CHANNEL = "sdes_focus_starts_v2"

    fun build(ctx: Context, title: String, message: String, silent: Boolean): Notification {
        val tap = PendingIntent.getActivity(ctx, 0,
            Intent(ctx, MainActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_CLEAR_TOP),
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT)
        val manager = ctx.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        val builder = if (Build.VERSION.SDK_INT >= 26) {
            val id = if (silent) "sdes_guard" else CHANNEL
            val name = if (silent) "App Shield" else "Focus starts"
            val importance = if (silent) NotificationManager.IMPORTANCE_LOW else NotificationManager.IMPORTANCE_HIGH
            manager.createNotificationChannel(NotificationChannel(id, name, importance))
            Notification.Builder(ctx, id)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(ctx).apply {
                if (!silent) setDefaults(Notification.DEFAULT_ALL).setPriority(Notification.PRIORITY_HIGH)
            }
        }
        if (Build.VERSION.SDK_INT >= 31) {
            builder.setForegroundServiceBehavior(Notification.FOREGROUND_SERVICE_IMMEDIATE)
        }
        return builder.setContentTitle(title).setContentText(message)
            .setSmallIcon(R.drawable.ic_focus).setContentIntent(tap).setOnlyAlertOnce(true).build()
    }

    fun finished(ctx: Context, report: SessionResult) {
        val prefs = FocusScheduler.prefs(ctx)
        if (report.end <= prefs.getLong("lastReport", 0L)) return
        val manager = ctx.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        if (!manager.areNotificationsEnabled()) return
        val status = if (report.stopped) "Timer stopped" else "Session complete"
        val attempts = prefs.getInt("hits." + report.key, 0)
        val text = report.title + " · " + report.score + "/100 · " + attempts + " blocked attempts"
        val alert = build(ctx, status, text, false)
        alert.flags = Notification.FLAG_AUTO_CANCEL
        manager.notify(8889, alert)
        prefs.edit().putLong("lastReport", report.end).apply()
    }

    fun unavailable(ctx: Context) {
        val manager = ctx.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        if (manager.areNotificationsEnabled()) {
            manager.notify(8890, build(ctx, "Focus needs attention", "Open SDES to resume App Shield.", false))
        }
    }
}
