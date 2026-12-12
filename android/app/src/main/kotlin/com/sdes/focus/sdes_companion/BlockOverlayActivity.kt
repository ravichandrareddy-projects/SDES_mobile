package com.sdes.focus.sdes_companion

import android.app.Activity
import android.content.Intent
import android.graphics.Color
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.os.Build
import android.os.Bundle
import android.util.Log
import android.view.Gravity
import android.view.View
import android.view.WindowManager
import android.widget.LinearLayout
import android.widget.TextView

/**
 * Curved Liquid Glass native block overlay shown by BlockerService whenever
 * a restricted app is opened during an active Focus or Laptop-Strict session.
 */
class BlockOverlayActivity : Activity() {

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)

        val blockedPkg = intent.getStringExtra("blocked_package") ?: "Unknown App"
        Log.d("BlockOverlayActivity", "Showing curved glass block overlay for: $blockedPkg")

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
        window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
        setContentView(buildUI(blockedPkg))
    }

    private fun buildUI(blockedPkg: String): View {
        val root = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER
            background = GradientDrawable(
                GradientDrawable.Orientation.TOP_BOTTOM,
                intArrayOf(
                    Color.parseColor("#080E22"),
                    Color.parseColor("#050814"),
                    Color.parseColor("#03050D")
                )
            )
            setPadding(dp(24), dp(40), dp(24), dp(40))
        }

        // Curved translucent glass card
        val card = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER_HORIZONTAL
            setPadding(dp(26), dp(34), dp(26), dp(30))
            background = GradientDrawable(
                GradientDrawable.Orientation.TL_BR,
                intArrayOf(
                    Color.parseColor("#CC162240"),
                    Color.parseColor("#D90B1226")
                )
            ).apply {
                cornerRadius = dp(28).toFloat()
                setStroke(dp(1), Color.parseColor("#66EF4444"))
            }
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                LinearLayout.LayoutParams.WRAP_CONTENT
            )
        }

        // Shield badge circle
        val shieldCircle = TextView(this).apply {
            text = "🛡"
            textSize = 44f
            gravity = Gravity.CENTER
            val sz = dp(92)
            layoutParams = LinearLayout.LayoutParams(sz, sz).apply {
                gravity = Gravity.CENTER_HORIZONTAL
            }
            background = GradientDrawable().apply {
                shape = GradientDrawable.OVAL
                setColor(Color.parseColor("#29EF4444"))
                setStroke(dp(2), Color.parseColor("#88EF4444"))
            }
        }
        card.addView(shieldCircle)
        card.addView(spacer(22))

        card.addView(TextView(this).apply {
            text = "SDES SHIELD ACTIVE"
            setTextColor(Color.parseColor("#F87171"))
            textSize = 19f
            typeface = Typeface.DEFAULT_BOLD
            gravity = Gravity.CENTER
            letterSpacing = 0.12f
        })
        card.addView(spacer(12))

        val appLabel = try {
            packageManager.getApplicationLabel(
                packageManager.getApplicationInfo(blockedPkg, 0)
            ).toString()
        } catch (_: Exception) {
            blockedPkg
        }

        card.addView(TextView(this).apply {
            text = "\"$appLabel\" is locked during your active focus session."
            setTextColor(Color.parseColor("#E2E8F0"))
            textSize = 15f
            gravity = Gravity.CENTER
        })
        card.addView(spacer(8))

        card.addView(TextView(this).apply {
            text = "Stay disciplined — return to your mission."
            setTextColor(Color.parseColor("#94A3B8"))
            textSize = 13f
            gravity = Gravity.CENTER
        })
        card.addView(spacer(28))

        // Curved luminous pill CTA button
        val backBtn = TextView(this).apply {
            text = "BACK TO SDES"
            setTextColor(Color.WHITE)
            textSize = 14f
            typeface = Typeface.DEFAULT_BOLD
            gravity = Gravity.CENTER
            letterSpacing = 0.08f
            setPadding(dp(28), dp(15), dp(28), dp(15))
            background = GradientDrawable(
                GradientDrawable.Orientation.TL_BR,
                intArrayOf(
                    Color.parseColor("#8B5CF6"),
                    Color.parseColor("#06B6D4")
                )
            ).apply {
                cornerRadius = dp(18).toFloat()
                setStroke(dp(1), Color.parseColor("#55FFFFFF"))
            }
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                LinearLayout.LayoutParams.WRAP_CONTENT
            )
            setOnClickListener { openSDES() }
        }
        card.addView(backBtn)
        card.addView(spacer(16))

        card.addView(TextView(this).apply {
            text = "Go to Home Screen"
            setTextColor(Color.parseColor("#94A3B8"))
            textSize = 13f
            gravity = Gravity.CENTER
            setPadding(dp(12), dp(8), dp(12), dp(8))
            setOnClickListener { goHome() }
        })

        root.addView(card)
        return root
    }

    private fun dp(value: Int): Int =
        (value * resources.displayMetrics.density).toInt()

    private fun spacer(heightDp: Int): View =
        View(this).apply {
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                dp(heightDp)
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
        goHome()
    }
}
