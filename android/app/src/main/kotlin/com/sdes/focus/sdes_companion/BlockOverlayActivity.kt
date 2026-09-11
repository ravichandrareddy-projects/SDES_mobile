package com.sdes.focus.sdes_companion

import android.app.Activity
import android.app.admin.DevicePolicyManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.graphics.Color
import android.graphics.Typeface
import android.os.Build
import android.os.Bundle
import android.util.Log
import android.view.Gravity
import android.view.View
import android.view.WindowManager
import android.widget.Button
import android.widget.LinearLayout
import android.widget.TextView

/**
 * Block overlay: shown by BlockerService when a blocked app is detected.
 *
 * Behaviour (matches Regain-style enforcement):
 *  1. Lock the screen immediately via DevicePolicyManager.lockNow()
 *     (works because RegainDeviceAdminReceiver is active).
 *  2. Show on top of the lock screen so the user sees WHY they were locked.
 *  3. Back button → home screen (not the blocked app).
 *  4. "Back to SDES" button → open MainActivity.
 */
class BlockOverlayActivity : Activity() {

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)

        val blockedPkg = intent.getStringExtra("blocked_package") ?: "Unknown App"
        Log.d("BlockOverlayActivity", "Showing block overlay for: $blockedPkg")

        // ── Window flags: show over lock screen, keep display ready ──────────
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O_MR1) {
            setShowWhenLocked(true)
            setTurnScreenOn(false)
        } else {
            @Suppress("DEPRECATION")
            window.addFlags(
                WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED or
                WindowManager.LayoutParams.FLAG_DISMISS_KEYGUARD
            )
        }
        // Prevent screenshots of the enforcement overlay
        window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)

        // ── Build UI programmatically (no XML layout dependency) ─────────
        setContentView(buildUI(blockedPkg))
    }

    private fun buildUI(blockedPkg: String): View {
        val root = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER
            setBackgroundColor(Color.parseColor("#09090B"))
            setPadding(dp(32), dp(48), dp(32), dp(48))
        }

        // Shield icon emoji label
        root.addView(TextView(this).apply {
            text = "🛡"
            textSize = 72f
            gravity = Gravity.CENTER
        })

        root.addView(spacer(24))

        // FOCUS SESSION ACTIVE
        root.addView(TextView(this).apply {
            text = "FOCUS SESSION ACTIVE"
            setTextColor(Color.parseColor("#FF3B30"))
            textSize = 20f
            typeface = Typeface.DEFAULT_BOLD
            gravity = Gravity.CENTER
            letterSpacing = 0.12f
        })

        root.addView(spacer(16))

        // Blocked app info
        val appLabel = try {
            packageManager.getApplicationLabel(
                packageManager.getApplicationInfo(blockedPkg, 0)
            ).toString()
        } catch (_: Exception) { blockedPkg }

        root.addView(TextView(this).apply {
            text = "\"$appLabel\" is blocked during your focus session."
            setTextColor(Color.parseColor("#CBD5E1"))
            textSize = 15f
            gravity = Gravity.CENTER
            setPadding(0, 0, 0, 0)
        })

        root.addView(spacer(12))

        root.addView(TextView(this).apply {
            text = "Please continue your focus session."
            setTextColor(Color.parseColor("#64748B"))
            textSize = 13f
            gravity = Gravity.CENTER
        })

        root.addView(spacer(48))

        // Back to SDES button
        root.addView(Button(this).apply {
            text = "BACK TO SDES"
            setBackgroundColor(Color.parseColor("#5E5CE6"))
            setTextColor(Color.WHITE)
            textSize = 14f
            typeface = Typeface.DEFAULT_BOLD
            setPadding(dp(32), dp(14), dp(32), dp(14))
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.WRAP_CONTENT,
                LinearLayout.LayoutParams.WRAP_CONTENT
            ).apply { gravity = Gravity.CENTER_HORIZONTAL }
            setOnClickListener { openSDES() }
        })

        root.addView(spacer(20))

        // Dismiss to home
        root.addView(TextView(this).apply {
            text = "or go to home screen"
            setTextColor(Color.parseColor("#475569"))
            textSize = 12f
            gravity = Gravity.CENTER
            setOnClickListener { goHome() }
        })

        return root
    }

    private fun dp(value: Int): Int =
        (value * resources.displayMetrics.density).toInt()

    private fun spacer(heightDp: Int): View =
        View(this).apply {
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, dp(heightDp)
            )
        }

    private fun openSDES() {
        val intent = Intent(this, MainActivity::class.java).apply {
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP)
        }
        startActivity(intent)
        finish()
    }

    private fun goHome() {
        startActivity(
            Intent(Intent.ACTION_MAIN).apply {
                addCategory(Intent.CATEGORY_HOME)
                flags = Intent.FLAG_ACTIVITY_NEW_TASK
            }
        )
        finish()
    }

    @Deprecated("Deprecated in Java")
    override fun onBackPressed() {
        // Prevent returning to the blocked app — go home instead
        goHome()
    }
}
