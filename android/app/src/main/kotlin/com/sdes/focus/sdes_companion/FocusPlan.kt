package com.sdes.focus.sdes_companion

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build
import android.util.Log
import org.json.JSONObject

internal data class FocusWindow(
    val id: String,
    val title: String,
    val start: Long,
    val end: Long,
    val apps: Set<String>,
    val blockAll: Boolean,
    val allowed: Set<String>
) {
    fun blocks(pkg: String) = if (blockAll) pkg !in allowed else pkg in apps
}

internal data class SessionResult(val key: String, val title: String, val end: Long, val stopped: Boolean, val score: Int)

internal data class FocusPlan(
    val windows: List<FocusWindow>,
    val always: Set<String>,
    val results: List<SessionResult> = emptyList()
) {
    fun active(now: Long) = windows.lastOrNull { it.start <= now && now < it.end }
    fun next(now: Long) = (windows.flatMap { listOf(it.start, it.end) } + results.map { it.end }).filter { it > now }.minOrNull()

    fun nextReminder(now: Long) = windows.firstOrNull { it.start - LEAD > now }
    fun dueReminder(now: Long) = windows.lastOrNull { it.start > now && it.start - LEAD <= now }

    companion object {
        const val LEAD = 5 * 60_000L
        private fun JSONObject.packages(key: String): Set<String> {
            val list = optJSONArray(key) ?: return emptySet()
            return (0 until list.length()).map { list.getString(it) }.toSet()
        }

        fun parse(raw: String): FocusPlan {
            val json = JSONObject(raw)
            val items = json.optJSONArray("windows")
            val windows = List(items?.length() ?: 0) { index ->
                val item = items!!.getJSONObject(index)
                FocusWindow(
                    item.getString("id"), item.getString("title"),
                    item.getLong("start"), item.getLong("end"),
                    item.packages("apps"), item.optBoolean("blockAll"), item.packages("allowed")
                )
            }
            val reports = json.optJSONArray("reports")
            val results = List(reports?.length() ?: 0) { index ->
                val item = reports!!.getJSONObject(index)
                SessionResult(item.getString("key"), item.getString("title"),
                    item.getLong("end"), item.getBoolean("stopped"), item.getInt("score"))
            }
            return FocusPlan(windows.sortedBy { it.start }, json.packages("always"), results)
        }
    }
}

// A wake-up is only a signal to re-read the latest plan. An obsolete alarm,
// service intent or sticky restart cannot re-engage a cancelled session.
internal object FocusScheduler {
    private const val KEY = "plan"
    fun prefs(ctx: Context) = ctx.getSharedPreferences("focus_windows", Context.MODE_PRIVATE)
    fun read(ctx: Context) = FocusPlan.parse(prefs(ctx).getString(KEY, null) ?: "{}")

    fun replace(ctx: Context, raw: String) {
        val plan = FocusPlan.parse(raw)
        check(prefs(ctx).edit().putString(KEY, raw).commit()) { "Could not save focus schedule" }
        reconcile(ctx, plan)
    }

    // Keep previews separate from the allow-while-idle timer. The reminder
    // must never spend the idle wake-up allowance needed by a session start.
    const val PREVIEW = "com.sdes.focus.REMIND"
    fun reminders(ctx: Context, plan: FocusPlan, now: Long) {
        val alarms = ctx.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val signal = PendingIntent.getBroadcast(ctx, 1,
            Intent(ctx, ScheduleReceiver::class.java).setAction(PREVIEW),
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT)
        // A start/end broadcast can arrive at the exact same instant as a preview.
        // Consume the armed start once, whichever receiver runs first.
        val prefs = prefs(ctx)
        val armed = prefs.getLong("reminderStart", -1L)
        val upcoming = plan.nextReminder(now)
        val nextStart = upcoming?.start ?: -1L
        if (armed != nextStart) prefs.edit().putLong("reminderStart", nextStart).apply()
        if (upcoming == null) {
            alarms.cancel(signal)
        } else {
            val at = upcoming.start - FocusPlan.LEAD
            try {
                alarms.setExact(AlarmManager.RTC_WAKEUP, at, signal)
            } catch (_: SecurityException) {
                alarms.set(AlarmManager.RTC_WAKEUP, at, signal)
            }
        }
        val due = plan.dueReminder(now)
        FocusNotifications.preview(ctx, due, due?.start == armed, now)
    }

    fun reconcile(ctx: Context, plan: FocusPlan = read(ctx)) {
        val now = System.currentTimeMillis()
        val alarms = ctx.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val signal = PendingIntent.getBroadcast(
            ctx, 0, Intent(ctx, ScheduleReceiver::class.java),
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
        )
        val next = plan.next(now)
        if (next == null) {
            alarms.cancel(signal)
        } else {
            try {
                if (Build.VERSION.SDK_INT >= 31 && !alarms.canScheduleExactAlarms()) {
                    alarms.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, next, signal)
                } else {
                    alarms.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, next, signal)
                }
            } catch (_: SecurityException) {
                alarms.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, next, signal)
            }
        }
        reminders(ctx, plan, now)
        val finished = plan.results.filter { it.end <= now }.maxByOrNull { it.end }
        if (finished != null && now - finished.end < 3600000L) {
            FocusNotifications.finished(ctx, finished)
        }
        val intent = Intent(ctx, ScheduleForegroundService::class.java)
        if (plan.active(now) == null && plan.always.isEmpty()) {
            ctx.stopService(intent)
        } else if (Build.VERSION.SDK_INT >= 26) {
            ctx.startForegroundService(intent)
        } else {
            ctx.startService(intent)
        }
    }
}

class ScheduleReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        try {
            if (intent.action == FocusScheduler.PREVIEW) {
                FocusScheduler.reminders(context, FocusScheduler.read(context), System.currentTimeMillis())
                return
            }
            FocusScheduler.reconcile(context)
        } catch (error: Exception) {
            Log.e("FocusScheduler", "Could not resume focus service", error)
            FocusNotifications.unavailable(context)
        }
    }
}
