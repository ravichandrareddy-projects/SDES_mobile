package com.sdes.focus.sdes_companion

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.app.usage.UsageEvents
import android.app.usage.UsageStatsManager
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.graphics.Color
import android.graphics.PixelFormat
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.hardware.display.DisplayManager
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.provider.Settings
import android.util.Log
import android.view.Display
import android.view.Gravity
import android.view.View
import android.view.WindowManager
import android.widget.LinearLayout
import android.widget.TextView

/**
 * ScheduleForegroundService — Bulletproof Android 8–17 App Blocking Engine.
 *
 * Mirrors BePresent's proven zero-Accessibility architecture:
 *  - Uses ONLY Usage Access (GET_USAGE_STATS) + Display Over Other Apps (SYSTEM_ALERT_WINDOW).
 *  - Runs as FOREGROUND_SERVICE_TYPE_SPECIAL_USE (no Android 15+ dataSync timeout!).
 *  - Uses official Android 11+ WindowContext (createDisplayContext -> createWindowContext)
 *    for WindowManager.addView() so TYPE_APPLICATION_OVERLAY NEVER fails on Android 12–17.
 */
class ScheduleForegroundService : Service() {

    private val handler = Handler(Looper.getMainLooper())
    private var overlayView: View? = null
    private var overlayWindowManager: WindowManager? = null
    private var currentlyOverlaidPkg: String? = null
    private var currentForegroundPkg: String? = null
    private var lastEventScanMs: Long = 0L
    private var lastDismissedPkg: String? = null
    private var lastDismissedAtMs: Long = 0L

    private val monitorRunnable = object : Runnable {
        override fun run() {
            try {
                checkForegroundAndEnforce()
            } catch (e: Exception) {
                Log.e(TAG, "Monitor loop error: ${e.message}", e)
            } finally {
                handler.postDelayed(this, POLL_INTERVAL_MS)
            }
        }
    }

    companion object {
        private const val TAG = "ScheduleForegroundSvc"
        const val CHANNEL_ID = "sdes_focus_session"
        const val NOTIF_ID = 8888
        private const val POLL_INTERVAL_MS = 400L

        const val EXTRA_BLOCK_ID = "block_id"
        const val EXTRA_TITLE = "block_title"
        const val EXTRA_APPS = "block_apps"
        const val EXTRA_ALWAYS_ONLY = "always_only"
        const val EXTRA_BLOCK_ALL = "block_all"
        const val EXTRA_ALLOWED_APPS = "allowed_apps"

        fun start(
            ctx: Context,
            blockId: String,
            title: String,
            apps: ArrayList<String>,
            alwaysOnly: Boolean = false,
            blockAll: Boolean = false,
            allowedApps: ArrayList<String> = arrayListOf()
        ) {
            val intent = Intent(ctx, ScheduleForegroundService::class.java).apply {
                putExtra(EXTRA_BLOCK_ID, blockId)
                putExtra(EXTRA_TITLE, title)
                putStringArrayListExtra(EXTRA_APPS, apps)
                putExtra(EXTRA_ALWAYS_ONLY, alwaysOnly)
                putExtra(EXTRA_BLOCK_ALL, blockAll)
                putStringArrayListExtra(EXTRA_ALLOWED_APPS, allowedApps)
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
        BlockerService.restoreFromPrefs(this)
        val alwaysOnly = intent?.getBooleanExtra(EXTRA_ALWAYS_ONLY, false) ?: false
        val title = intent?.getStringExtra(EXTRA_TITLE) ?: "Focus Session"
        val apps = intent?.getStringArrayListExtra(EXTRA_APPS)?.toList() ?: emptyList()
        val blockAll = intent?.getBooleanExtra(EXTRA_BLOCK_ALL, false) ?: false
        val allowedApps = intent?.getStringArrayListExtra(EXTRA_ALLOWED_APPS)?.toList() ?: emptyList()

        if (!alwaysOnly) {
            BlockerService.engage(this, apps, blockAll = blockAll, allowed = allowedApps)
        }

        val totalGuarded = if (BlockerService.isBlockingActive && BlockerService.blockAllMode) {
            -1 // indicates ALL apps except whitelist
        } else {
            (
                (if (BlockerService.isBlockingActive) BlockerService.blockedPackages else emptyList()) +
                    BlockerService.alwaysBlockedPackages
                ).distinct().size
        }

        Log.i(
            TAG,
            "Started '$title' totalGuarded=$totalGuarded alwaysOnly=$alwaysOnly overlay=${canDrawOverlays()}"
        )

        val notif = buildNotification(title, totalGuarded)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            startForeground(NOTIF_ID, notif, ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE)
        } else {
            startForeground(NOTIF_ID, notif)
        }

        lastEventScanMs = System.currentTimeMillis() - 15_000L
        handler.removeCallbacks(monitorRunnable)
        handler.post(monitorRunnable)

        return START_STICKY
    }

    override fun onDestroy() {
        handler.removeCallbacks(monitorRunnable)
        removeOverlay()
        if (BlockerService.alwaysBlockedPackages.isEmpty()) {
            BlockerService.disengage(this)
        }
        Log.i(TAG, "Service destroyed — overlay cleared")
        super.onDestroy()
    }

    private fun checkForegroundAndEnforce() {
        val activeFocus = BlockerService.isBlockingActive &&
            (BlockerService.blockAllMode || BlockerService.blockedPackages.isNotEmpty())
        val hasAlways = BlockerService.alwaysBlockedPackages.isNotEmpty()
        if (!activeFocus && !hasAlways) {
            removeOverlay()
            return
        }

        val fgPkg = detectForegroundPackage() ?: return
        if (fgPkg == "android" || fgPkg == "com.android.systemui") {
            return
        }

        if (fgPkg == packageName) {
            if (overlayView != null) removeOverlay()
            return
        }

        val blocked = BlockerService.isPackageBlockedNow(this, fgPkg)

        if (blocked) {
            val now = System.currentTimeMillis()
            if (fgPkg == lastDismissedPkg && (now - lastDismissedAtMs) < 1200L) {
                return
            }
            if (currentlyOverlaidPkg != fgPkg || overlayView == null) {
                Log.i(TAG, "BLOCKING FOREGROUND APP: $fgPkg")
                showShieldOverlay(fgPkg)
            }
        } else {
            if (overlayView != null) {
                removeOverlay()
            }
        }
    }

    private fun detectForegroundPackage(): String? {
        val usm = getSystemService(Context.USAGE_STATS_SERVICE) as? UsageStatsManager ?: return null
        val now = System.currentTimeMillis()
        val queryStart = if (lastEventScanMs > 0L) (lastEventScanMs - 2000L) else (now - 30_000L)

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

    private fun canDrawOverlays(): Boolean {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            Settings.canDrawOverlays(this)
        } else {
            true
        }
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

    private fun showShieldOverlay(blockedPkg: String) {
        if (!canDrawOverlays()) {
            Log.w(TAG, "Overlay permission not granted; launching BlockOverlayActivity fallback")
            launchFallbackActivity(blockedPkg)
            return
        }

        removeOverlay()
        try {
            val (uiCtx, wm) = obtainOverlayContextAndManager()
            val type = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY
            } else {
                @Suppress("DEPRECATION")
                WindowManager.LayoutParams.TYPE_PHONE
            }

            val params = WindowManager.LayoutParams(
                WindowManager.LayoutParams.MATCH_PARENT,
                WindowManager.LayoutParams.MATCH_PARENT,
                type,
                WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN or
                    WindowManager.LayoutParams.FLAG_LAYOUT_NO_LIMITS,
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

            val view = buildOverlayView(uiCtx, appLabel, blockedPkg)
            wm.addView(view, params)
            overlayView = view
            overlayWindowManager = wm
            currentlyOverlaidPkg = blockedPkg
            Log.i(TAG, "Overlay SHOWN successfully over $blockedPkg")
        } catch (e: Exception) {
            Log.e(TAG, "Failed to add WindowManager overlay: ${e.message}", e)
            launchFallbackActivity(blockedPkg)
        }
    }

    private fun launchFallbackActivity(blockedPkg: String) {
        try {
            val intent = Intent(this, BlockOverlayActivity::class.java).apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP)
                putExtra("blocked_package", blockedPkg)
            }
            startActivity(intent)
        } catch (e: Exception) {
            Log.e(TAG, "Fallback activity launch failed: ${e.message}")
        }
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

    private fun buildOverlayView(ctx: Context, appLabel: String, blockedPkg: String): View {
        val density = ctx.resources.displayMetrics.density
        fun dp(v: Int): Int = (v * density).toInt()
        fun spacer(h: Int): View = View(ctx).apply {
            layoutParams = LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, dp(h))
        }

        val root = LinearLayout(ctx).apply {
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

        val card = LinearLayout(ctx).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER_HORIZONTAL
            setPadding(dp(26), dp(34), dp(26), dp(28))
            background = GradientDrawable().apply {
                setColor(Color.WHITE)
                cornerRadius = dp(28).toFloat()
                setStroke(dp(1), Color.parseColor("#E6E3F0"))
            }
            elevation = dp(12).toFloat()
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                LinearLayout.LayoutParams.WRAP_CONTENT
            )
        }

        card.addView(TextView(ctx).apply {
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
        })
        card.addView(spacer(20))

        card.addView(TextView(ctx).apply {
            text = "$appLabel is Locked"
            setTextColor(Color.parseColor("#1A1536"))
            textSize = 24f
            typeface = Typeface.DEFAULT_BOLD
            gravity = Gravity.CENTER
        })
        card.addView(spacer(10))

        card.addView(TextView(ctx).apply {
            text = "Strict Discipline Enforcement System is guarding your focus session. Stay locked in."
            setTextColor(Color.parseColor("#433E5C"))
            textSize = 14f
            gravity = Gravity.CENTER
        })
        card.addView(spacer(26))

        card.addView(TextView(ctx).apply {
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
                lastDismissedPkg = blockedPkg
                lastDismissedAtMs = System.currentTimeMillis()
                currentForegroundPkg = packageName
                removeOverlay()
                try {
                    val intent = Intent(this@ScheduleForegroundService, MainActivity::class.java).apply {
                        addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP)
                    }
                    startActivity(intent)
                } catch (_: Exception) {}
            }
        })
        card.addView(spacer(12))

        card.addView(TextView(ctx).apply {
            text = "Go to Home Screen"
            setTextColor(Color.parseColor("#716C8A"))
            textSize = 13.5f
            typeface = Typeface.DEFAULT_BOLD
            gravity = Gravity.CENTER
            setPadding(dp(12), dp(10), dp(12), dp(10))
            setOnClickListener {
                lastDismissedPkg = blockedPkg
                lastDismissedAtMs = System.currentTimeMillis()
                currentForegroundPkg = null
                removeOverlay()
                try {
                    startActivity(
                        Intent(Intent.ACTION_MAIN).apply {
                            addCategory(Intent.CATEGORY_HOME)
                            flags = Intent.FLAG_ACTIVITY_NEW_TASK
                        }
                    )
                } catch (_: Exception) {}
            }
        })

        root.addView(card)
        return root
    }

    private fun buildNotification(title: String, appCount: Int): Notification {
        createChannel()

        val tapIntent = Intent(this, MainActivity::class.java).apply {
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP)
            putExtra("from_focus_notification", true)
        }
        val pendingFlags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M)
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        else PendingIntent.FLAG_UPDATE_CURRENT

        val tapPending = PendingIntent.getActivity(this, 0, tapIntent, pendingFlags)

        val bodyText = when {
            appCount < 0 -> "Strict Shield active • Blocking ALL non-allowed apps."
            appCount > 0 -> "Guarding $appCount blocked app${if (appCount == 1) "" else "s"} • Stay locked in."
            else -> "Focus session running • Stay disciplined."
        }

        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(this, CHANNEL_ID)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(this)
        }

        return builder
            .setContentTitle("SDES Shield: $title")
            .setContentText(bodyText)
            .setSmallIcon(android.R.drawable.ic_lock_idle_alarm)
            .setContentIntent(tapPending)
            .setOngoing(true)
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
                    "SDES Focus Shield",
                    NotificationManager.IMPORTANCE_LOW
                ).apply {
                    description = "Active app-blocking shield monitor"
                    setShowBadge(false)
                }
                nm.createNotificationChannel(ch)
            }
        }
    }
}
