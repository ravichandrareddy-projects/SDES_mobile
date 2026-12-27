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

    fun preview(ctx: Context, window: FocusWindow?, delivered: Boolean, now: Long) {
        val manager = ctx.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        val prefs = FocusScheduler.prefs(ctx)
        val key = window?.let { it.id + "_" + it.start + "_" + it.title }
        val previous = prefs.getString("preview", null)
        if (previous == key) return
        if (previous != null) {
            manager.cancel(8891)
            prefs.edit().remove("preview").apply()
        }
        if (!delivered || window == null || !manager.areNotificationsEnabled()) return
        val time = android.text.format.DateFormat.getTimeFormat(ctx).format(java.util.Date(window.start))
        val minutes = (window.start - now + 59_999L) / 60_000L
        val title = if (minutes == 1L) "Focus starts in 1 minute" else "Focus starts in $minutes minutes"
        val alert = build(ctx, title, window.title + " · " + time, false)
        alert.flags = Notification.FLAG_AUTO_CANCEL
        manager.notify(8891, alert)
        prefs.edit().putString("preview", key).apply()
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
