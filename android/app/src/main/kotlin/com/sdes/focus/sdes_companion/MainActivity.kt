package com.sdes.focus.sdes_companion

import android.app.AlarmManager
import android.app.PendingIntent
import android.app.admin.DevicePolicyManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.PowerManager
import android.provider.Settings
import androidx.annotation.NonNull
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity: FlutterActivity() {
    private val BLOCKER_CHANNEL = "com.sdes.focus/blocker"
    private val ALARM_CHANNEL = "com.sdes.focus/alarm"
    private val PERMISSIONS_CHANNEL = "com.sdes.focus/permissions"
    private val BOOT_CHANNEL = "com.sdes.focus/boot"

    override fun configureFlutterEngine(@NonNull flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, BLOCKER_CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "startBlocking" -> {
                    val apps = call.argument<List<String>>("apps") ?: listOf()
                    val title = call.argument<String>("title") ?: "Focus Session"
                    val blockAll = call.argument<Boolean>("blockAll") ?: false
                    val allowedApps = call.argument<List<String>>("allowedApps") ?: listOf()
                    BlockerService.engage(this, apps, blockAll = blockAll, allowed = allowedApps)
                    try {
                        ScheduleForegroundService.start(
                            this,
                            "active_focus",
                            title,
                            ArrayList(apps),
                            alwaysOnly = false,
                            blockAll = blockAll,
                            allowedApps = ArrayList(allowedApps)
                        )
                    } catch (e: Exception) {
                        android.util.Log.e("MainActivity", "ScheduleForegroundService.start failed", e)
                    }
                    result.success(
                        mapOf(
                            "engaged" to true,
                            "accessibilityEnabled" to isAccessibilityServiceEnabled(this, BlockerService::class.java),
                            "overlayEnabled" to canDrawOverlays(),
                            "serviceRunning" to BlockerService.isServiceRunning,
                            "blockedCount" to BlockerService.blockedPackages.size,
                            "blockAll" to blockAll
                        )
                    )
                }
                "updateAlwaysBlocked" -> {
                    val apps = call.argument<List<String>>("apps") ?: listOf()
                    BlockerService.updateAlwaysBlocked(this, apps)
                    if (apps.isNotEmpty()) {
                        try {
                            ScheduleForegroundService.start(
                                this,
                                "always_guard",
                                "Always-On Shield",
                                ArrayList(apps),
                                alwaysOnly = true
                            )
                        } catch (e: Exception) {
                        android.util.Log.e("MainActivity", "ScheduleForegroundService.start failed", e)
                    }
                    } else if (!BlockerService.isBlockingActive) {
                        ScheduleForegroundService.stop(this)
                    }
                    result.success(true)
                }
                "stopBlocking" -> {
                    BlockerService.disengage(this)
                    if (BlockerService.alwaysBlockedPackages.isEmpty()) {
                        ScheduleForegroundService.stop(this)
                    } else {
                        try {
                            ScheduleForegroundService.start(
                                this,
                                "always_guard",
                                "Always-On Shield",
                                ArrayList(BlockerService.alwaysBlockedPackages.toList()),
                                alwaysOnly = true
                            )
                        } catch (e: Exception) {
                        android.util.Log.e("MainActivity", "ScheduleForegroundService.start failed", e)
                    }
                    }
                    result.success(true)
                }
                "checkPermission" -> {
                    val isEnabled = isAccessibilityServiceEnabled(this, BlockerService::class.java)
                    result.success(isEnabled)
                }
                "getShieldDiagnostics" -> {
                    result.success(
                        mapOf(
                            "accessibilityEnabled" to isAccessibilityServiceEnabled(this, BlockerService::class.java),
                            "overlayEnabled" to canDrawOverlays(),
                            "serviceRunning" to BlockerService.isServiceRunning,
                            "blockingActive" to BlockerService.isBlockingActive,
                            "blockedCount" to BlockerService.blockedPackages.size,
                            "alwaysBlockedCount" to BlockerService.alwaysBlockedPackages.size,
                            "attempts" to BlockerService.getBlockedAttempts(this)
                        )
                    )
                }
                "openSettings" -> {
                    startActivity(Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS))
                    result.success(true)
                }
                else -> result.notImplemented()
            }
        }

        // Boot / re-arm channel
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, BOOT_CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "rearmAlarms" -> {
                    BootCompletedReceiver.rearmAlarms(this)
                    result.success(true)
                }
                "stopFocusService" -> {
                    ScheduleForegroundService.stop(this)
                    result.success(true)
                }
                else -> result.notImplemented()
            }
        }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, ALARM_CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "scheduleExactAlarm" -> {
                    val timeMs = call.argument<Long>("timeMs") ?: 0L
                    val requestId = call.argument<String>("requestId") ?: "default"
                    val title = call.argument<String>("title") ?: "Focus session"
                    val apps = call.argument<List<String>>("apps") ?: listOf()
                    val blockAllArg = call.argument<Boolean>("blockAll") ?: false
                    val allowedArg = call.argument<List<String>>("allowedApps") ?: listOf()
                    scheduleAlarm(timeMs, requestId, title, apps, blockAllArg, allowedArg)
                    result.success(true)
                }
                "cancelAlarm" -> {
                    val requestId = call.argument<String>("requestId") ?: "default"
                    cancelAlarm(requestId)
                    result.success(true)
                }
                "consumeAutoStart" -> {
                    val payload = pendingAutoStart
                    pendingAutoStart = null
                    result.success(payload)
                }
                else -> result.notImplemented()
            }
        }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, PERMISSIONS_CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "checkNotificationAccess" -> result.success(isNotificationAccessEnabled())
                "openNotificationAccess" -> {
                    try {
                        startActivity(Intent(Settings.ACTION_NOTIFICATION_LISTENER_SETTINGS))
                    } catch (_: Exception) {
                        startActivity(Intent(Settings.ACTION_SETTINGS))
                    }
                    result.success(true)
                }
                "checkOverlay" -> result.success(canDrawOverlays())
                "openOverlay" -> {
                    try {
                        val intent = Intent(
                            Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
                            Uri.parse("package:$packageName")
                        )
                        startActivity(intent)
                    } catch (_: Exception) {
                        startActivity(Intent(Settings.ACTION_SETTINGS))
                    }
                    result.success(true)
                }
                "checkAccessibility" -> {
                    val isEnabled = isAccessibilityServiceEnabled(this, BlockerService::class.java)
                    result.success(isEnabled)
                }
                "openAccessibility" -> {
                    startActivity(Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS))
                    result.success(true)
                }
                "checkDeviceAdmin" -> result.success(isDeviceAdminActive())
                "requestDeviceAdmin" -> {
                    val component = ComponentName(this, RegainDeviceAdminReceiver::class.java)
                    val intent = Intent(DevicePolicyManager.ACTION_ADD_DEVICE_ADMIN).apply {
                        putExtra(DevicePolicyManager.EXTRA_DEVICE_ADMIN, component)
                        putExtra(
                            DevicePolicyManager.EXTRA_ADD_EXPLANATION,
                            "SDES needs device admin to protect focus sessions from being uninstalled mid-session (like Regain)."
                        )
                    }
                    startActivity(intent)
                    result.success(true)
                }
                "checkBatteryOptimization" -> result.success(isBatteryExempt())
                "openBatteryOptimization" -> {
                    try {
                        val intent = Intent(
                            Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS,
                            Uri.parse("package:$packageName")
                        )
                        startActivity(intent)
                    } catch (_: Exception) {
                        startActivity(Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS))
                    }
                    result.success(true)
                }
                "checkExactAlarm" -> result.success(canScheduleExactAlarms())
                "openExactAlarm" -> {
                    try {
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                            val intent = Intent(
                                Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM,
                                Uri.parse("package:$packageName")
                            )
                            startActivity(intent)
                        } else {
                            startActivity(Intent(Settings.ACTION_SETTINGS))
                        }
                    } catch (_: Exception) {
                        startActivity(Intent(Settings.ACTION_SETTINGS))
                    }
                    result.success(true)
                }
                "openAppSettings" -> {
                    try {
                        val intent = Intent(
                            Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                            Uri.parse("package:$packageName")
                        )
                        startActivity(intent)
                    } catch (_: Exception) {
                        startActivity(Intent(Settings.ACTION_SETTINGS))
                    }
                    result.success(true)
                }
                "checkUsageAccess" -> result.success(hasUsageAccess())
                "openUsageAccess" -> {
                    try {
                        startActivity(Intent(Settings.ACTION_USAGE_ACCESS_SETTINGS))
                    } catch (_: Exception) {
                        startActivity(Intent(Settings.ACTION_SETTINGS))
                    }
                    result.success(true)
                }
                "getDeviceAttestation" -> {
                    result.success(buildDeviceAttestation())
                }
                else -> result.notImplemented()
            }
        }
    }

    override fun onCreate(savedInstanceState: android.os.Bundle?) {
        super.onCreate(savedInstanceState)
        stashAutoStart(intent)
        // Re-arm any alarms that may have been lost (reboot, app update, etc.)
        // This is a cheap SharedPreferences read — no performance impact.
        BootCompletedReceiver.rearmAlarms(this)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        stashAutoStart(intent)
    }

    private fun stashAutoStart(intent: Intent?) {
        if (intent?.getBooleanExtra("auto_start", false) == true) {
            pendingAutoStart = mapOf(
                "blockId" to (intent.getStringExtra("block_id") ?: ""),
                "title" to (intent.getStringExtra("block_title") ?: "Focus session"),
                "apps" to (intent.getStringArrayListExtra("block_apps")?.toList() ?: listOf<String>())
            )
        }
    }

    private fun alarmIntent(
        requestId: String,
        title: String,
        apps: List<String>,
        blockAll: Boolean = false,
        allowed: List<String> = listOf()
    ): Intent {
        return Intent(this, ScheduleReceiver::class.java).apply {
            putExtra("block_id", requestId)
            putExtra("block_title", title)
            putStringArrayListExtra("block_apps", ArrayList(apps))
            putExtra("block_all", blockAll)
            putStringArrayListExtra("allowed_apps", ArrayList(allowed))
        }
    }

    private fun pendingFlags(): Int {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        } else {
            PendingIntent.FLAG_UPDATE_CURRENT
        }
    }

    private fun scheduleAlarm(
        timeMs: Long,
        requestId: String,
        title: String,
        apps: List<String>,
        blockAll: Boolean = false,
        allowed: List<String> = listOf()
    ) {
        val alarmManager = getSystemService(Context.ALARM_SERVICE) as AlarmManager
        // Unique requestCode per block: old code used 0 for everything, so
        // multiple sessions overwrote each other and only one ever fired.
        val pendingIntent = PendingIntent.getBroadcast(
            this, requestId.hashCode(), alarmIntent(requestId, title, apps, blockAll, allowed), pendingFlags()
        )
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            alarmManager.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, timeMs, pendingIntent)
        } else {
            alarmManager.setExact(AlarmManager.RTC_WAKEUP, timeMs, pendingIntent)
        }
    }

    private fun cancelAlarm(requestId: String) {
        try {
            val alarmManager = getSystemService(Context.ALARM_SERVICE) as AlarmManager
            val pendingIntent = PendingIntent.getBroadcast(
                this, requestId.hashCode(), alarmIntent(requestId, "", listOf()), pendingFlags()
            )
            alarmManager.cancel(pendingIntent)
            pendingIntent.cancel()
        } catch (_: Exception) {
        }
    }

    companion object {
        @Volatile
        private var pendingAutoStart: Map<String, Any>? = null
    }

    private fun isAccessibilityServiceEnabled(context: Context, accessibilityService: Class<*>): Boolean {
        val expectedComponentName = ComponentName(context, accessibilityService)
        val enabledServicesSetting = Settings.Secure.getString(context.contentResolver, Settings.Secure.ENABLED_ACCESSIBILITY_SERVICES)
            ?: return false
        val colonSplitter = android.text.TextUtils.SimpleStringSplitter(':')
        colonSplitter.setString(enabledServicesSetting)
        while (colonSplitter.hasNext()) {
            val componentNameString = colonSplitter.next()
            val enabledService = ComponentName.unflattenFromString(componentNameString)
            if (enabledService != null && enabledService == expectedComponentName) return true
        }
        return false
    }

    private fun isNotificationAccessEnabled(): Boolean {
        val flat = Settings.Secure.getString(contentResolver, "enabled_notification_listeners")
            ?: return false
        return flat.contains(packageName)
    }

    private fun canDrawOverlays(): Boolean {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            Settings.canDrawOverlays(this)
        } else {
            true
        }
    }

    private fun isDeviceAdminActive(): Boolean {
        return try {
            val dpm = getSystemService(Context.DEVICE_POLICY_SERVICE) as DevicePolicyManager
            val component = ComponentName(this, RegainDeviceAdminReceiver::class.java)
            dpm.isAdminActive(component)
        } catch (_: Exception) {
            false
        }
    }

    private fun isBatteryExempt(): Boolean {
        return try {
            val pm = getSystemService(Context.POWER_SERVICE) as PowerManager
            pm.isIgnoringBatteryOptimizations(packageName)
        } catch (_: Exception) {
            false
        }
    }

    private fun canScheduleExactAlarms(): Boolean {
        return try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                val am = getSystemService(Context.ALARM_SERVICE) as AlarmManager
                am.canScheduleExactAlarms()
            } else {
                true
            }
        } catch (_: Exception) {
            false
        }
    }

    private fun buildDeviceAttestation(): Map<String, Any> {
        val pm = packageManager
        val hasTouchscreen = pm.hasSystemFeature(android.content.pm.PackageManager.FEATURE_TOUCHSCREEN)
        val hasTelephony = pm.hasSystemFeature(android.content.pm.PackageManager.FEATURE_TELEPHONY)
        val rawFingerprint = "${Build.FINGERPRINT}|${Build.BOARD}|${Build.HARDWARE}|${Build.MODEL}"
        val androidId = try {
            Settings.Secure.getString(contentResolver, Settings.Secure.ANDROID_ID) ?: ""
        } catch (_: Exception) {
            ""
        }
        val fpHash = try {
            val md = java.security.MessageDigest.getInstance("SHA-256")
            md.digest("$rawFingerprint|$androidId".toByteArray())
                .joinToString("") { "%02x".format(it) }
                .take(24)
        } catch (_: Exception) {
            rawFingerprint.hashCode().toString()
        }

        val combined = listOf(
            Build.FINGERPRINT,
            Build.MODEL,
            Build.MANUFACTURER,
            Build.BRAND,
            Build.DEVICE,
            Build.PRODUCT,
            Build.HARDWARE
        ).joinToString(" ").lowercase()

        val isEmulator = combined.contains("generic") ||
            combined.contains("unknown") ||
            combined.contains("emulator") ||
            combined.contains("sdk_gphone") ||
            combined.contains("goldfish") ||
            combined.contains("ranchu") ||
            combined.contains("genymotion") ||
            combined.contains("vbox") ||
            Build.MODEL.contains("Android SDK built for", ignoreCase = true)

        return mapOf(
            "platform" to "android",
            "deviceType" to "mobile",
            "manufacturer" to (Build.MANUFACTURER ?: ""),
            "brand" to (Build.BRAND ?: ""),
            "model" to (Build.MODEL ?: ""),
            "device" to (Build.DEVICE ?: ""),
            "hardware" to (Build.HARDWARE ?: ""),
            "sdkInt" to Build.VERSION.SDK_INT,
            "isPhysicalDevice" to !isEmulator,
            "hasTouchscreen" to hasTouchscreen,
            "hasTelephony" to hasTelephony,
            "hasAccessibilityBlocker" to isAccessibilityServiceEnabled(this, BlockerService::class.java),
            "fingerprintHash" to fpHash
        )
    }

    private fun hasUsageAccess(): Boolean {
        return try {
            val appOps = getSystemService(Context.APP_OPS_SERVICE) as android.app.AppOpsManager
            val mode = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                appOps.unsafeCheckOpNoThrow(
                    "android:get_usage_stats",
                    android.os.Process.myUid(),
                    packageName
                )
            } else {
                @Suppress("DEPRECATION")
                appOps.checkOpNoThrow(
                    "android:get_usage_stats",
                    android.os.Process.myUid(),
                    packageName
                )
            }
            mode == android.app.AppOpsManager.MODE_ALLOWED
        } catch (_: Exception) {
            false
        }
    }
}
