package com.sdes.focus.sdes_companion

import android.accessibilityservice.AccessibilityService
import android.content.Context
import android.content.Intent
import android.util.Log
import android.view.accessibility.AccessibilityEvent

class BlockerService : AccessibilityService() {

    companion object {
        private const val PREFS = "sdes_blocker_prefs"
        private const val KEY_ACTIVE = "is_blocking_active"
        private const val KEY_PACKAGES = "blocked_packages"

        // In-memory cache (fast path). Companion booleans reset on process death —
        // we write-through to SharedPreferences so the service can restore state
        // after the OS kills and re-connects it.
        var isBlockingActive = false
            set(value) {
                field = value
                _appContext?.let { ctx ->
                    ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
                        .edit().putBoolean(KEY_ACTIVE, value).apply()
                }
            }

        var blockedPackages = listOf<String>()
            set(value) {
                field = value
                _appContext?.let { ctx ->
                    ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
                        .edit().putStringSet(KEY_PACKAGES, value.toSet()).apply()
                }
            }

        // Weak application context — set once the service connects so that
        // companion property setters can persist even before the service body runs.
        @Volatile
        internal var _appContext: Context? = null

        /** Restore blocking state from disk after a process restart. */
        fun restoreFromPrefs(ctx: Context) {
            _appContext = ctx.applicationContext
            val prefs = ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            isBlockingActive = prefs.getBoolean(KEY_ACTIVE, false)
            val rawPkgs = prefs.all[KEY_PACKAGES]
            val pkgs = mutableListOf<String>()
            if (rawPkgs is Set<*>) {
                for (item in rawPkgs) if (item is String) pkgs.add(item)
            } else if (rawPkgs is String) {
                try {
                    if (rawPkgs.startsWith("[")) {
                        val jsonArr = org.json.JSONArray(rawPkgs)
                        for (i in 0 until jsonArr.length()) pkgs.add(jsonArr.getString(i))
                    } else if (rawPkgs.isNotEmpty()) {
                        pkgs.add(rawPkgs)
                    }
                } catch (e: Exception) {
                    Log.w("BlockerService", "Error reading packages: ${e.message}")
                }
            }
            blockedPackages = pkgs
            Log.d("BlockerService", "Restored state: active=$isBlockingActive pkgs=${blockedPackages.size}")
        }

        /** Called by ScheduleForegroundService / ScheduleReceiver to atomically
         *  enable blocking without needing a live Activity. */
        fun engage(ctx: Context, packages: List<String>) {
            _appContext = ctx.applicationContext
            isBlockingActive = true
            blockedPackages = packages
            ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
                .edit()
                .putBoolean(KEY_ACTIVE, true)
                .putStringSet(KEY_PACKAGES, packages.toSet())
                .apply()
            Log.d("BlockerService", "Engaged blocking for ${packages.size} packages")
        }

        /** Stop blocking and clear persisted state. */
        fun disengage(ctx: Context) {
            _appContext = ctx.applicationContext
            isBlockingActive = false
            blockedPackages = emptyList()
            ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
                .edit()
                .putBoolean(KEY_ACTIVE, false)
                .remove(KEY_PACKAGES)
                .apply()
            Log.d("BlockerService", "Disengaged blocking and cleared disk prefs")
        }
    }

    override fun onServiceConnected() {
        super.onServiceConnected()
        // Restore after OS reconnects the accessibility service (process death recovery).
        restoreFromPrefs(this)
        Log.d("BlockerService", "onServiceConnected: active=$isBlockingActive")
    }

    override fun onAccessibilityEvent(event: AccessibilityEvent?) {
        if (event == null) return

        // Lazily set context on first event (extra safety net).
        if (_appContext == null) restoreFromPrefs(this)

        if (!isBlockingActive) return

        if (event.eventType == AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED) {
            val pkg = event.packageName?.toString() ?: return
            if (blockedPackages.contains(pkg)) {
                Log.d("BlockerService", "Blocked app detected: $pkg — showing overlay")
                val intent = Intent(this, BlockOverlayActivity::class.java).apply {
                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TASK)
                    putExtra("blocked_package", pkg)
                }
                startActivity(intent)
            }
        }
    }

    override fun onInterrupt() {
        Log.d("BlockerService", "onInterrupt called")
    }
}

