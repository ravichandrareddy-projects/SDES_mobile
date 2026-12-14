package com.sdes.focus.sdes_companion

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.util.Log

/**
 * ScheduleReceiver — fires when an exact alarm (set via AlarmManager) reaches
 * the scheduled block start time.
 *
 * KEY FIX: Previously this receiver called context.startActivity(launchIntent)
 * which cold-launched the full Flutter UI and kept the screen on all night,
 * draining the battery from 80% to 30% (1:30 AM → 10 AM).
 *
 * New behaviour:
 *  1. Start ScheduleForegroundService (headless — no screen wake, no Flutter).
 *  2. Foreground service engages BlockerService state + posts a silent notification.
 *  3. Flutter UI only opens if the user TAPS the notification (their choice).
 *  4. Screen stays off. Battery is not drained. Device does not heat up.
 */
class ScheduleReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        // Reboot re-arm is handled entirely by BootCompletedReceiver — nothing here.
        if (intent.action == Intent.ACTION_BOOT_COMPLETED) return

        val blockId = intent.getStringExtra("block_id") ?: ""
        val title   = intent.getStringExtra("block_title") ?: "Focus session"
        val apps    = intent.getStringArrayListExtra("block_apps") ?: arrayListOf()
        val blockAll = intent.getBooleanExtra("block_all", false)
        val allowed = intent.getStringArrayListExtra("allowed_apps") ?: arrayListOf()

        Log.d("ScheduleReceiver", "Alarm fired: '$title' ($blockId) — ${apps.size} apps to block")

        // Start headless foreground service — engages blocking without opening Flutter.
        ScheduleForegroundService.start(context, blockId, title, apps, blockAll = blockAll, allowedApps = allowed)
    }
}
