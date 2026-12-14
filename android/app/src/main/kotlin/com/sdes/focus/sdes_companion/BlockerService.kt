package com.sdes.focus.sdes_companion

import android.accessibilityservice.AccessibilityService
import android.app.usage.UsageStatsManager
import android.content.Context
import android.content.Intent
import android.graphics.Color
import android.graphics.PixelFormat
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import android.util.Log
import android.view.Gravity
import android.view.View
import android.view.WindowManager
import android.view.accessibility.AccessibilityEvent
import android.widget.LinearLayout
import android.widget.TextView

/**
 * Bulletproof Android 8–17 App Blocking Engine for SDES (Strict Discipline Enforcement System).
 *
 * Uses three redundant layers so modern Android Background Activity Launch (BAL)
 * restrictions and gesture-recents switching NEVER bypass blocking:
 *  1. Event inspection on WINDOW_STATE_CHANGED, WINDOWS_CHANGED, WINDOW_CONTENT_CHANGED
 *     checking BOTH event.packageName AND rootInActiveWindow.packageName.
 *  2. 800ms active foreground watchdog loop while blocking is engaged (checks active windows
 *     + UsageStatsManager fallback when granted).
 *  3. Triple-action intervention:
 *     (a) performGlobalAction(GLOBAL_ACTION_HOME) — immediately exits blocked app on all APIs.
 *     (b) Native TYPE_APPLICATION_OVERLAY full-screen shield via WindowManager (immune to BAL).
 *     (c) BlockOverlayActivity fallback when overlay permission is not granted.
 */
class BlockerService : AccessibilityService() {

    private val handler = Handler(Looper.getMainLooper())
    private var overlayView: View? = null
    private var lastBlockedPkg: String = ""
    private var lastBlockedTimeMs: Long = 0L

    private val watchdogRunnable = object : Runnable {
        override fun run() {
            try {
                if (isBlockingActive && (blockAllMode || blockedPackages.isNotEmpty())) {
                    val fg = detectForegroundPackage()
                    if (fg != null && shouldBlockPackage(fg)) {
                        enforceBlock(fg)
                    }
                }
            } catch (e: Exception) {
                Log.w(TAG, "Watchdog error: ${e.message}")
            } finally {
                handler.postDelayed(this, WATCHDOG_INTERVAL_MS)
            }
        }
    }

    companion object {
        private const val TAG = "BlockerService"
        private const val PREFS = "sdes_blocker_prefs"
        private const val KEY_ACTIVE = "is_blocking_active"
        private const val KEY_PACKAGES = "blocked_packages"
        private const val KEY_ALWAYS_PACKAGES = "always_blocked_packages"
        private const val KEY_BLOCK_ALL = "block_all_mode"
        private const val KEY_ALLOWED_PACKAGES = "allowed_packages"
        private const val KEY_ATTEMPTS = "blocked_attempts_count"
        private const val WATCHDOG_INTERVAL_MS = 800L
        private const val DEBOUNCE_MS = 900L

        @Volatile
        internal var _appContext: Context? = null

        @Volatile
        var isServiceRunning: Boolean = false

        var isBlockingActive: Boolean = false
            set(value) {
                field = value
                _appContext?.let { ctx ->
                    ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
                        .edit().putBoolean(KEY_ACTIVE, value).apply()
                }
            }

        var blockedPackages: List<String> = emptyList()
            set(value) {
                field = value
                _appContext?.let { ctx ->
                    ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
                        .edit().putStringSet(KEY_PACKAGES, value.toSet()).apply()
                }
            }

        var alwaysBlockedPackages: Set<String> = emptySet()
            set(value) {
                field = value
                _appContext?.let { ctx ->
                    ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
                        .edit().putStringSet(KEY_ALWAYS_PACKAGES, value).apply()
                }
            }

        var blockAllMode: Boolean = false
            set(value) {
                field = value
                _appContext?.let { ctx ->
                    ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
                        .edit().putBoolean(KEY_BLOCK_ALL, value).apply()
                }
            }

        var allowedPackages: Set<String> = emptySet()
            set(value) {
                field = value
                _appContext?.let { ctx ->
                    ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
                        .edit().putStringSet(KEY_ALLOWED_PACKAGES, value).apply()
                }
            }

        fun restoreFromPrefs(ctx: Context) {
            _appContext = ctx.applicationContext
            val prefs = ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            isBlockingActive = prefs.getBoolean(KEY_ACTIVE, false)
            blockedPackages = readStringSet(prefs, KEY_PACKAGES)
            alwaysBlockedPackages = readStringSet(prefs, KEY_ALWAYS_PACKAGES).toSet()
            blockAllMode = prefs.getBoolean(KEY_BLOCK_ALL, false)
            allowedPackages = readStringSet(prefs, KEY_ALLOWED_PACKAGES).toSet()
            Log.d(
                TAG,
                "Restored state: active=$isBlockingActive blockAll=$blockAllMode focusPkgs=${blockedPackages.size} allowedPkgs=${allowedPackages.size} alwaysPkgs=${alwaysBlockedPackages.size}"
            )
        }

        private fun readStringSet(prefs: android.content.SharedPreferences, key: String): List<String> {
            val raw = prefs.all[key]
            val out = mutableListOf<String>()
            if (raw is Set<*>) {
                for (item in raw) if (item is String && item.isNotBlank()) out.add(item.trim())
            } else if (raw is String && raw.isNotBlank()) {
                try {
                    if (raw.startsWith("[")) {
                        val arr = org.json.JSONArray(raw)
                        for (i in 0 until arr.length()) {
                            val s = arr.getString(i).trim()
                            if (s.isNotEmpty()) out.add(s)
                        }
                    } else {
                        out.add(raw.trim())
                    }
                } catch (_: Exception) {}
            }
            return out
        }

        fun engage(
            ctx: Context,
            packages: List<String>,
            blockAll: Boolean = false,
            allowed: List<String> = emptyList()
        ) {
            _appContext = ctx.applicationContext
            val clean = packages.map { it.trim() }.filter { it.isNotEmpty() && it != ctx.packageName }.distinct()
            val cleanAllowed = allowed.map { it.trim() }.filter { it.isNotEmpty() }.toSet()
            isBlockingActive = true
            blockedPackages = clean
            blockAllMode = blockAll
            allowedPackages = cleanAllowed
            ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
                .edit()
                .putBoolean(KEY_ACTIVE, true)
                .putStringSet(KEY_PACKAGES, clean.toSet())
                .putBoolean(KEY_BLOCK_ALL, blockAll)
                .putStringSet(KEY_ALLOWED_PACKAGES, cleanAllowed)
                .apply()
            Log.d(TAG, "Engaged blocking: blockAll=$blockAll focusPkgs=${clean.size} allowed=${cleanAllowed.size}")
        }

        fun isSystemExemptPackage(ctx: Context, pkg: String): Boolean {
            if (pkg.isBlank() || pkg == ctx.packageName) return true
            if (pkg == "android" || pkg == "com.android.systemui" || pkg == "com.android.settings") return true
            if (pkg.contains("launcher") || pkg.contains("inputmethod") || pkg.contains("gboard") ||
                pkg.contains("keyboard") || pkg.contains("dialer") || pkg.contains("telecom") ||
                pkg.contains("incallui") || pkg.contains("permissioncontroller") ||
                pkg.contains("packageinstaller")
            ) {
                return true
            }
            // Check default Home launcher dynamically
            try {
                val homeIntent = Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_HOME)
                val homePkg = ctx.packageManager.resolveActivity(homeIntent, 0)?.activityInfo?.packageName
                if (pkg == homePkg) return true
            } catch (_: Exception) {}
            return false
        }

        fun isPackageBlockedNow(ctx: Context, pkg: String): Boolean {
            if (isSystemExemptPackage(ctx, pkg)) return false
            if (alwaysBlockedPackages.contains(pkg)) return true
            if (!isBlockingActive) return false
            if (blockAllMode) {
                return !allowedPackages.contains(pkg)
            }
            return blockedPackages.contains(pkg)
        }

        fun updateAlwaysBlocked(ctx: Context, packages: List<String>) {
            _appContext = ctx.applicationContext
            val clean = packages.map { it.trim() }.filter { it.isNotEmpty() && it != ctx.packageName }.toSet()
            alwaysBlockedPackages = clean
            ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
                .edit()
                .putStringSet(KEY_ALWAYS_PACKAGES, clean)
                .apply()
            Log.d(TAG, "Updated always-blocked packages: ${clean.size}")
        }

        fun disengage(ctx: Context) {
            _appContext = ctx.applicationContext
            isBlockingActive = false
            blockedPackages = emptyList()
            ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
                .edit()
                .putBoolean(KEY_ACTIVE, false)
                .remove(KEY_PACKAGES)
                .apply()
            Log.d(TAG, "Disengaged blocking and cleared disk prefs")
        }

        fun getBlockedAttempts(ctx: Context): Int {
            return ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE).getInt(KEY_ATTEMPTS, 0)
        }

        private fun incrementBlockedAttempts(ctx: Context) {
            val prefs = ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            val next = prefs.getInt(KEY_ATTEMPTS, 0) + 1
            prefs.edit().putInt(KEY_ATTEMPTS, next).apply()
        }
    }

    override fun onServiceConnected() {
        super.onServiceConnected()
        isServiceRunning = true
        restoreFromPrefs(this)
        handler.removeCallbacks(watchdogRunnable)
        handler.postDelayed(watchdogRunnable, WATCHDOG_INTERVAL_MS)
        Log.d(TAG, "onServiceConnected: active=$isBlockingActive pkgs=${blockedPackages.size}")
    }

    override fun onDestroy() {
        isServiceRunning = false
        handler.removeCallbacks(watchdogRunnable)
        removeOverlay()
        super.onDestroy()
    }

    override fun onAccessibilityEvent(event: AccessibilityEvent?) {
        if (event == null) return
        if (_appContext == null) restoreFromPrefs(this)

        val hasFocusBlock = isBlockingActive && (blockAllMode || blockedPackages.isNotEmpty())
        val hasAlwaysBlock = alwaysBlockedPackages.isNotEmpty()
        if (!hasFocusBlock && !hasAlwaysBlock) return

        val type = event.eventType
        if (type != AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED &&
            type != AccessibilityEvent.TYPE_WINDOWS_CHANGED &&
            type != AccessibilityEvent.TYPE_WINDOW_CONTENT_CHANGED
        ) {
            return
        }

        val eventPkg = event.packageName?.toString()
        val rootPkg = try {
            rootInActiveWindow?.packageName?.toString()
        } catch (_: Exception) {
            null
        }

        val candidate = when {
            eventPkg != null && shouldBlockPackage(eventPkg) -> eventPkg
            rootPkg != null && shouldBlockPackage(rootPkg) -> rootPkg
            else -> null
        }

        if (candidate != null) {
            enforceBlock(candidate)
        }
    }

    private fun detectForegroundPackage(): String? {
        try {
            val rootPkg = rootInActiveWindow?.packageName?.toString()
            if (!rootPkg.isNullOrBlank() && shouldBlockPackage(rootPkg)) {
                return rootPkg
            }
        } catch (_: Exception) {}

        // Also check interactive windows (handles split-screen / picture-in-picture)
        try {
            for (win in windows) {
                val p = win.root?.packageName?.toString()
                if (!p.isNullOrBlank() && shouldBlockPackage(p)) {
                    return p
                }
            }
        } catch (_: Exception) {}

        // Fallback to UsageStatsManager if Usage Access was granted
        try {
            val usm = getSystemService(Context.USAGE_STATS_SERVICE) as? UsageStatsManager
            if (usm != null) {
                val end = System.currentTimeMillis()
                val stats = usm.queryUsageStats(UsageStatsManager.INTERVAL_DAILY, end - 10_000L, end)
                val latest = stats?.maxByOrNull { it.lastTimeUsed }?.packageName
                if (!latest.isNullOrBlank() && shouldBlockPackage(latest)) {
                    return latest
                }
            }
        } catch (_: Exception) {}

        return null
    }

    private fun shouldBlockPackage(pkg: String): Boolean {
        return isPackageBlockedNow(this, pkg)
    }

    private fun enforceBlock(pkg: String) {
        val now = System.currentTimeMillis()
        if (pkg == lastBlockedPkg && (now - lastBlockedTimeMs) < DEBOUNCE_MS) {
            return
        }
        lastBlockedPkg = pkg
        lastBlockedTimeMs = now
        incrementBlockedAttempts(this)

        Log.d(TAG, "ENFORCING BLOCK on $pkg (overlay=${canDrawOverlay()})")

        // Layer 1: Immediately exit blocked app to Home screen (immune to Android 14-17 BAL limits)
        try {
            performGlobalAction(GLOBAL_ACTION_HOME)
        } catch (e: Exception) {
            Log.w(TAG, "GLOBAL_ACTION_HOME failed: ${e.message}")
        }

        // Layer 2: Show full-screen native WindowManager overlay if Display Over Other Apps is granted
        if (canDrawOverlay()) {
            handler.post { showNativeOverlay(pkg) }
            return
        }

        // Layer 3: Fallback to BlockOverlayActivity
        try {
            val intent = Intent(this, BlockOverlayActivity::class.java).apply {
                addFlags(
                    Intent.FLAG_ACTIVITY_NEW_TASK or
                        Intent.FLAG_ACTIVITY_SINGLE_TOP or
                        Intent.FLAG_ACTIVITY_REORDER_TO_FRONT
                )
                putExtra("blocked_package", pkg)
            }
            startActivity(intent)
        } catch (e: Exception) {
            Log.w(TAG, "Fallback BlockOverlayActivity launch failed: ${e.message}")
        }
    }

    private fun canDrawOverlay(): Boolean {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            Settings.canDrawOverlays(this)
        } else {
            true
        }
    }

    private fun showNativeOverlay(blockedPkg: String) {
        removeOverlay()
        try {
            val wm = getSystemService(Context.WINDOW_SERVICE) as WindowManager
            val overlayType = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY
            } else {
                @Suppress("DEPRECATION")
                WindowManager.LayoutParams.TYPE_PHONE
            }

            val params = WindowManager.LayoutParams(
                WindowManager.LayoutParams.MATCH_PARENT,
                WindowManager.LayoutParams.MATCH_PARENT,
                overlayType,
                WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN or
                    WindowManager.LayoutParams.FLAG_FULLSCREEN,
                PixelFormat.TRANSLUCENT
            ).apply {
                gravity = Gravity.CENTER
            }

            val appLabel = try {
                packageManager.getApplicationLabel(
                    packageManager.getApplicationInfo(blockedPkg, 0)
                ).toString()
            } catch (_: Exception) {
                blockedPkg
            }

            val view = buildDaylightOverlayView(appLabel)
            wm.addView(view, params)
            overlayView = view
        } catch (e: Exception) {
            Log.w(TAG, "WindowManager overlay failed: ${e.message}")
        }
    }

    private fun removeOverlay() {
        val current = overlayView ?: return
        overlayView = null
        try {
            val wm = getSystemService(Context.WINDOW_SERVICE) as WindowManager
            wm.removeViewImmediate(current)
        } catch (_: Exception) {}
    }

    private fun buildDaylightOverlayView(appLabel: String): View {
        val root = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER
            background = GradientDrawable(
                GradientDrawable.Orientation.TL_BR,
                intArrayOf(
                    Color.parseColor("#FAF8FF"),
                    Color.parseColor("#F1ECFF"),
                    Color.parseColor("#E4F6EE")
                )
            )
            setPadding(dp(26), dp(48), dp(26), dp(48))
        }

        val card = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER_HORIZONTAL
            setPadding(dp(26), dp(34), dp(26), dp(28))
            background = GradientDrawable().apply {
                setColor(Color.WHITE)
                cornerRadius = dp(28).toFloat()
                setStroke(dp(2), Color.parseColor("#E6E3F0"))
            }
            elevation = dp(12).toFloat()
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                LinearLayout.LayoutParams.WRAP_CONTENT
            )
        }

        val badge = TextView(this).apply {
            text = "SDES SHIELD ACTIVE"
            setTextColor(Color.parseColor("#DC2626"))
            textSize = 11f
            typeface = Typeface.DEFAULT_BOLD
            letterSpacing = 0.12f
            setPadding(dp(14), dp(6), dp(14), dp(6))
            background = GradientDrawable().apply {
                setColor(Color.parseColor("#FEE2E2"))
                cornerRadius = dp(999).toFloat()
            }
        }
        card.addView(badge)
        card.addView(spacer(20))

        card.addView(TextView(this).apply {
            text = "$appLabel is Locked"
            setTextColor(Color.parseColor("#1A1536"))
            textSize = 24f
            typeface = Typeface.DEFAULT_BOLD
            gravity = Gravity.CENTER
        })
        card.addView(spacer(10))

        card.addView(TextView(this).apply {
            text = "Strict Discipline Enforcement System is guarding your focus session. Stay locked in on your goal."
            setTextColor(Color.parseColor("#433E5C"))
            textSize = 14f
            gravity = Gravity.CENTER
        })
        card.addView(spacer(26))

        val backToSdesBtn = TextView(this).apply {
            text = "Return to SDES"
            setTextColor(Color.WHITE)
            textSize = 15f
            typeface = Typeface.DEFAULT_BOLD
            gravity = Gravity.CENTER
            setPadding(dp(24), dp(15), dp(24), dp(15))
            background = GradientDrawable().apply {
                setColor(Color.parseColor("#1A1536"))
                cornerRadius = dp(999).toFloat()
            }
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                LinearLayout.LayoutParams.WRAP_CONTENT
            )
            setOnClickListener {
                removeOverlay()
                try {
                    val intent = Intent(this@BlockerService, MainActivity::class.java).apply {
                        addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP)
                    }
                    startActivity(intent)
                } catch (_: Exception) {}
            }
        }
        card.addView(backToSdesBtn)
        card.addView(spacer(12))

        val dismissBtn = TextView(this).apply {
            text = "Go to Home Screen"
            setTextColor(Color.parseColor("#716C8A"))
            textSize = 13.5f
            typeface = Typeface.DEFAULT_BOLD
            gravity = Gravity.CENTER
            setPadding(dp(12), dp(10), dp(12), dp(10))
            setOnClickListener {
                removeOverlay()
                try {
                    performGlobalAction(GLOBAL_ACTION_HOME)
                } catch (_: Exception) {}
            }
        }
        card.addView(dismissBtn)

        root.addView(card)
        return root
    }

    private fun dp(value: Int): Int = (value * resources.displayMetrics.density).toInt()

    private fun spacer(heightDp: Int): View = View(this).apply {
        layoutParams = LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, dp(heightDp))
    }

    override fun onInterrupt() {
        Log.d(TAG, "onInterrupt called")
    }
}
