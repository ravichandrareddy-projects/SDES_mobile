package com.sdes.focus.sdes_companion

import android.app.*
import android.app.usage.UsageEvents
import android.app.usage.UsageStatsManager
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.graphics.PixelFormat
import android.hardware.display.DisplayManager
import android.os.*
import android.provider.Settings
import android.view.Display
import android.view.WindowManager
import android.view.View
import android.util.Log

class ScheduleForegroundService : Service() {
    companion object {
        private const val TAG = "AppShield"
        var running = false
            private set
    }

    private val handler = Handler(Looper.getMainLooper())
    private var plan = FocusPlan(emptyList(), emptySet())
    private var active: FocusWindow? = null
    private var currentForegroundPkg: String? = null
    private var lastEventScanMs = 0L
    private var overlayView: View? = null
    private var overlayWindowManager: WindowManager? = null
    private var currentlyOverlaidPkg: String? = null

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        plan = FocusScheduler.read(this)
        val now = System.currentTimeMillis()
        val window = plan.active(now)
        if (window != active) removeOverlay()
        active = window
        val until = window?.let { android.text.format.DateFormat.getTimeFormat(this).format(java.util.Date(it.end)) }
        val notification = FocusNotifications.build(
            this, window?.let { "Focus started · " + it.title } ?: "App Shield",
            if (until != null) "Focus until $until" else "Always blocked · " + plan.always.size + " apps",
            window == null
        ).apply { this.flags = this.flags or Notification.FLAG_ONGOING_EVENT }
        val notificationId = window?.let { 10000 + (it.id + it.start).hashCode().ushr(1) / 2 } ?: 8888
        if (Build.VERSION.SDK_INT >= 34) {
            startForeground(notificationId, notification, ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE)
        } else {
            startForeground(notificationId, notification)
        }
        running = true
        handler.removeCallbacks(monitor)
        if (window == null && plan.always.isEmpty()) {
            stopSelf(startId)
            return START_NOT_STICKY
        }
        handler.post(monitor)
        return START_STICKY
    }

    override fun onDestroy() {
        running = false
        handler.removeCallbacks(monitor)
        removeOverlay()
        stopForeground(STOP_FOREGROUND_REMOVE)
        super.onDestroy()
    }

    private val monitor = object : Runnable {
        override fun run() {
            val now = System.currentTimeMillis()
            // Check expiry before any foreground lookup, including while the phone is locked.
            if (active != plan.active(now)) {
                removeOverlay()
                try {
                    FocusScheduler.reconcile(this@ScheduleForegroundService)
                } catch (error: Exception) {
                    Log.e(TAG, "Failed to transition session", error)
                    stopSelf()
                }
                return
            }
            val interactive = getSystemService(PowerManager::class.java)?.isInteractive == true
            if (interactive && Settings.canDrawOverlays(this@ScheduleForegroundService)) {
                val pkg = detectForegroundPackage()
                if (pkg == null || catalog.exempt(pkg) || (pkg !in plan.always && active?.blocks(pkg) != true)) {
                    removeOverlay()
                } else if (pkg != currentlyOverlaidPkg) {
                    showShield(pkg)
                }
            } else removeOverlay()
            val delay = if (interactive) 400L else 5000L
            handler.postDelayed(this, minOf(delay, active?.let { it.end - now } ?: delay))
        }
    }

    private val catalog by lazy { AppCatalog(this) }

    private fun showShield(pkg: String) {
        removeOverlay()
        try {
            val (ui, wm) = obtainOverlayContextAndManager()
            @Suppress("DEPRECATION")
            val type = if (Build.VERSION.SDK_INT >= 26) WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY
                else WindowManager.LayoutParams.TYPE_PHONE
            val params = WindowManager.LayoutParams(-1, -1, type,
                WindowManager.LayoutParams.FLAG_HARDWARE_ACCELERATED or
                    WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN or
                    WindowManager.LayoutParams.FLAG_ALT_FOCUSABLE_IM,
                PixelFormat.OPAQUE
            ).apply {
                // Paint behind the system bars. Only the controls respect safe insets.
                softInputMode = WindowManager.LayoutParams.SOFT_INPUT_ADJUST_NOTHING
                windowAnimations = 0
                if (Build.VERSION.SDK_INT >= 30) {
                    setFitInsetsTypes(0)
                    layoutInDisplayCutoutMode = WindowManager.LayoutParams.LAYOUT_IN_DISPLAY_CUTOUT_MODE_ALWAYS
                } else {
                    flags = flags or WindowManager.LayoutParams.FLAG_LAYOUT_NO_LIMITS
                    if (Build.VERSION.SDK_INT >= 28) {
                        layoutInDisplayCutoutMode = WindowManager.LayoutParams.LAYOUT_IN_DISPLAY_CUTOUT_MODE_SHORT_EDGES
                    }
                }
            }
            val view = ShieldView.create(ui, pkg, active, pkg in plan.always) {
                try {
                    startActivity(Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_HOME)
                        .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
                    // Keep the opaque cover up until the launcher takes over.
                    // Removing it immediately exposes the video during the home transition.
                } catch (error: Exception) {
                    Log.w(TAG, "Cannot open launcher", error)
                }
            }
            wm.addView(view, params)
            overlayWindowManager = wm
            overlayView = view
            currentlyOverlaidPkg = pkg
            val prefs = FocusScheduler.prefs(this)
            val edit = prefs.edit().putInt("attempts", prefs.getInt("attempts", 0) + 1)
            active?.let {
                val key = "hits." + it.id + "_" + it.start
                edit.putInt(key, prefs.getInt(key, 0) + 1)
            }
            edit.apply()
        } catch (error: Exception) {
            Log.w(TAG, "Cannot display shield", error)
        }
    }

    private fun detectForegroundPackage(): String? {
        val usm = getSystemService(Context.USAGE_STATS_SERVICE) as? UsageStatsManager ?: return null
        val now = System.currentTimeMillis()
        val queryStart = if (lastEventScanMs in 1..now) (lastEventScanMs - 2000L) else (now - 3600_000L)

        try {
            val events = usm.queryEvents(queryStart, now)
            val event = UsageEvents.Event()
            var latestResumePkg: String? = null
            var latestResumeTs = 0L
            while (events.hasNextEvent()) {
                events.getNextEvent(event)
                val type = event.eventType
                val pkg = event.packageName
                if (pkg.isNullOrBlank()) continue
                val isResume = type == UsageEvents.Event.ACTIVITY_RESUMED ||
                    @Suppress("DEPRECATION") (type == UsageEvents.Event.MOVE_TO_FOREGROUND)
                if (isResume && event.timeStamp >= latestResumeTs) {
                    latestResumeTs = event.timeStamp
                    latestResumePkg = pkg
                }
            }
            lastEventScanMs = now
            if (latestResumePkg != null) {
                currentForegroundPkg = latestResumePkg
            }
        } catch (e: Exception) {
            Log.e(TAG, "UsageStats queryEvents error: ${e.message}")
        }

        if (currentForegroundPkg != null) {
            return currentForegroundPkg
        }

        // Initial cold fallback via queryUsageStats
        try {
            val stats = usm.queryUsageStats(UsageStatsManager.INTERVAL_DAILY, now - 60_000L, now)
            val recent = stats?.maxByOrNull { it.lastTimeUsed }?.packageName
            if (!recent.isNullOrBlank()) {
                currentForegroundPkg = recent
                return recent
            }
        } catch (_: Exception) {}
        return null
    }

    private fun obtainOverlayContextAndManager(): Pair<Context, WindowManager> {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            try {
                val dm = getSystemService(Context.DISPLAY_SERVICE) as DisplayManager
                val defaultDisplay = dm.getDisplay(Display.DEFAULT_DISPLAY)
                if (defaultDisplay != null) {
                    val displayCtx = createDisplayContext(defaultDisplay)
                    val winCtx = displayCtx.createWindowContext(
                        WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY,
                        null
                    )
                    val wm = winCtx.getSystemService(WindowManager::class.java)
                    if (wm != null) {
                        return Pair(winCtx, wm)
                    }
                }
            } catch (e: Exception) {
                Log.w(TAG, "createWindowContext fallback: ${e.message}")
            }
        }
        val wm = getSystemService(Context.WINDOW_SERVICE) as WindowManager
        return Pair(this, wm)
    }

    private fun removeOverlay() {
        val current = overlayView ?: return
        val wm = overlayWindowManager ?: (getSystemService(Context.WINDOW_SERVICE) as? WindowManager)
        overlayView = null
        overlayWindowManager = null
        currentlyOverlaidPkg = null
        try {
            wm?.removeViewImmediate(current)
        } catch (_: Exception) {}
    }

}
