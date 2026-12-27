package com.sdes.focus.sdes_companion

import android.app.AlarmManager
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
    private val PERMISSIONS_CHANNEL = "com.sdes.focus/permissions"
    override fun configureFlutterEngine(@NonNull flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, BLOCKER_CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "egoEffects" -> {
                    val effects = (call.arguments as List<*>).filterIsInstance<String>().toSet()
                    FocusScheduler.prefs(this).edit().putStringSet("egoEffects", effects).apply()
                    result.success(null)
                }
                "previewEgo" -> {
                    EgoPicker.show(this, (call.arguments as List<*>).filterIsInstance<String>().toSet())
                    result.success(null)
                }
                "openEgo" -> {
                    EgoPicker.show(this)
                    result.success(null)
                }
                "listApps" -> Thread {
                    try {
                        result.success(AppCatalog(applicationContext).list())
                    } catch (error: Exception) {
                        result.error("app_list", error.message, null)
                    }
                }.start()
                "replacePlan" -> {
                    try {
                        FocusScheduler.replace(this, call.arguments as String)
                        result.success(null)
                    } catch (error: Exception) {
                        result.error("focus_schedule", error.message, null)
                    }
                }
                "sessionAttempts" -> {
                    val prefs = FocusScheduler.prefs(this)
                    val keys = (call.arguments as List<*>).filterIsInstance<String>()
                    result.success(keys.associateWith { prefs.getInt("hits." + it, 0) })
                }
                "getShieldDiagnostics" -> {
                    val plan = FocusScheduler.read(this)
                    val active = plan.active(System.currentTimeMillis())
                    result.success(mapOf(
                        "overlayEnabled" to canDrawOverlays(),
                        "serviceRunning" to ScheduleForegroundService.running,
                        "blockingActive" to (active != null),
                        "blockedCount" to (active?.apps?.size ?: 0),
                        "alwaysBlockedCount" to plan.always.size,
                        "attempts" to FocusScheduler.prefs(this).getInt("attempts", 0)
                    ))
                }
                else -> result.notImplemented()
            }
        }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, PERMISSIONS_CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "checkNotificationAccess" -> result.success(
                    getSystemService(android.app.NotificationManager::class.java)?.areNotificationsEnabled() == true
                )
                "openNotificationAccess" -> {
                    startActivity(Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.parse("package:$packageName")))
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
            "hasAccessibilityBlocker" to false,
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
