package com.sdes.focus.sdes_companion

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build
import android.util.Log
import org.json.JSONArray
import org.json.JSONObject

/**
 * BootCompletedReceiver — fires on ACTION_BOOT_COMPLETED.
 *
 * The Android AlarmManager clears all alarms when the device reboots.
 * This receiver reads saved schedule blocks from SharedPreferences and
 * re-arms their exact alarms — no Flutter UI needed, no battery drain.
 *
 * Flow:
 *   Boot → BootCompletedReceiver.onReceive()
 *        → reads "schedule_blocks" from SharedPreferences
 *        → schedules AlarmManager.setExactAndAllowWhileIdle() for each future block
 *        → done (no activity launched, no screen woken)
 */
class BootCompletedReceiver : BroadcastReceiver() {

    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != Intent.ACTION_BOOT_COMPLETED) return
        Log.d("BootCompletedReceiver", "Boot completed — re-arming schedule alarms")
        rearmAlarms(context)
    }

    companion object {
        private const val LIST_PREFIX = "VGhpcyBpcyB0aGUgcHJlZml4IGZvciBhIGxpc3Qu"

        private fun readFlutterStringList(obj: Any?): List<String> {
            val out = mutableListOf<String>()
            try {
                if (obj is Set<*>) {
                    for (i in obj) if (i is String) out.add(i)
                } else if (obj is String) {
                    val s = if (obj.startsWith(LIST_PREFIX)) obj.substring(LIST_PREFIX.length) else obj
                    if (s.startsWith("[")) {
                        val arr = org.json.JSONArray(s)
                        for (i in 0 until arr.length()) out.add(arr.getString(i))
                    }
                }
            } catch (_: Exception) {}
            return out
        }

        /**
         * Re-arm alarms for all future schedule blocks stored in SharedPreferences.
         * Called from BootCompletedReceiver (boot) and MainActivity (on app open).
         */
        fun rearmAlarms(context: Context) {
            val prefs = context.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
            val rawObj = prefs.all["flutter.schedule_blocks"]
            val userWhitelist = readFlutterStringList(prefs.all["flutter.sdes_strict_whitelist_v1"])
            val raw = mutableListOf<String>()
            if (rawObj is Set<*>) {
                for (item in rawObj) {
                    if (item is String) raw.add(item)
                }
            } else if (rawObj is String) {
                try {
                    val stripped = if (rawObj.startsWith(LIST_PREFIX)) rawObj.substring(LIST_PREFIX.length) else rawObj
                    if (stripped.startsWith("[")) {
                        val jsonArr = org.json.JSONArray(stripped)
                        for (i in 0 until jsonArr.length()) {
                            raw.add(jsonArr.getString(i))
                        }
                    } else if (stripped.isNotEmpty()) {
                        raw.add(stripped)
                    }
                } catch (e: Exception) {
                    Log.w("BootCompletedReceiver", "Error parsing schedule_blocks JSON: ${e.message}")
                }
            }

            if (raw.isEmpty()) {
                Log.d("BootCompletedReceiver", "No schedule blocks found in prefs")
                return
            }

            val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
            val now = System.currentTimeMillis()
            var armed = 0

            for (jsonStr in raw) {
                try {
                    val obj = JSONObject(jsonStr)
                    val blockId = obj.optString("id", "")
                    val title   = obj.optString("title", "Focus session")
                    val startTime = obj.optString("startTime", "")
                    val isCompleted = obj.optBoolean("isCompleted", false)

                    if (blockId.isEmpty() || startTime.isEmpty() || isCompleted) continue

                    // Parse "h:mm a" format (e.g. "9:30 AM")
                    val timeMs = parseTimeToEpochMs(startTime, now) ?: continue
                    if (timeMs <= now) continue  // already passed

                    val apps = mutableListOf<String>()
                    val appsArr = obj.optJSONArray("blockedApps")
                    if (appsArr != null) {
                        for (i in 0 until appsArr.length()) apps.add(appsArr.getString(i))
                    }

                    val allowedList = mutableListOf<String>()
                    if (obj.optString("deviceMode", "both") != "laptop_strict") {
                        val allowedArr = obj.optJSONArray("mobileAllowedApps")
                        if (allowedArr != null) {
                            for (i in 0 until allowedArr.length()) allowedList.add(allowedArr.getString(i))
                        }
                        if (allowedList.isEmpty()) allowedList.addAll(userWhitelist)
                    }

                    val alarmIntent = Intent(context, ScheduleReceiver::class.java).apply {
                        putExtra("block_id", blockId)
                        putExtra("block_title", title)
                        putStringArrayListExtra("block_apps", ArrayList(apps))
                        putExtra("block_all", true)
                        putStringArrayListExtra("allowed_apps", ArrayList(allowedList))
                    }
                    val pendingFlags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M)
                        PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
                    else PendingIntent.FLAG_UPDATE_CURRENT

                    val pending = PendingIntent.getBroadcast(
                        context, blockId.hashCode(), alarmIntent, pendingFlags
                    )

                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                        alarmManager.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, timeMs, pending)
                    } else {
                        alarmManager.setExact(AlarmManager.RTC_WAKEUP, timeMs, pending)
                    }

                    armed++
                    Log.d("BootCompletedReceiver", "Re-armed alarm for '$title' at $timeMs")
                } catch (e: Exception) {
                    Log.e("BootCompletedReceiver", "Error parsing block: ${e.message}")
                }
            }
            Log.d("BootCompletedReceiver", "Re-armed $armed alarm(s)")
        }

        /**
         * Parse a time string like "9:30 AM" into an epoch millisecond timestamp
         * for today (or tomorrow if the time has already passed today).
         */
        private fun parseTimeToEpochMs(timeStr: String, nowMs: Long): Long? {
            return try {
                val sdf = java.text.SimpleDateFormat("h:mm a", java.util.Locale.US)
                val parsed = sdf.parse(timeStr) ?: return null
                val cal = java.util.Calendar.getInstance().apply {
                    timeInMillis = nowMs
                    set(java.util.Calendar.HOUR_OF_DAY, parsed.hours)
                    set(java.util.Calendar.MINUTE, parsed.minutes)
                    set(java.util.Calendar.SECOND, 0)
                    set(java.util.Calendar.MILLISECOND, 0)
                }
                var ms = cal.timeInMillis
                if (ms <= nowMs) ms += 86_400_000L // push to tomorrow
                ms
            } catch (e: Exception) {
                Log.e("BootCompletedReceiver", "Failed to parse time '$timeStr': ${e.message}")
                null
            }
        }
    }
}
