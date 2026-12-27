package com.sdes.focus.sdes_companion

import android.content.Context
import android.graphics.*
import android.graphics.drawable.GradientDrawable
import android.os.Build
import android.view.Gravity
import android.view.View
import android.widget.*
import android.view.WindowInsets

internal object ShieldView {
    fun create(ctx: Context, pkg: String, focus: FocusWindow?, home: () -> Unit): View {
        fun dp(n: Int) = (n * ctx.resources.displayMetrics.density).toInt()
        val info = ctx.packageManager.getApplicationInfo(pkg, 0)
        val label = info.loadLabel(ctx.packageManager)
        val until = focus?.let { android.text.format.DateFormat.getTimeFormat(ctx).format(java.util.Date(it.end)) }
        val column = LinearLayout(ctx).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER
            setPadding(dp(24), dp(20), dp(24), dp(20))
        }
        fun line(value: String, size: Float, color: String, space: Int) {
            column.addView(TextView(ctx).apply {
                text = value
                gravity = Gravity.CENTER
                textSize = size
                setTextColor(Color.parseColor(color))
                if (size != 16f) typeface = Typeface.DEFAULT_BOLD
                setPadding(0, dp(space), 0, 0)
            })
        }
        line(if (focus != null) "FOCUS  /  UNTIL $until" else "APP SHIELD  /  ALWAYS", 13f, "#79EFCD", 0)
        val prefs = FocusScheduler.prefs(ctx)
        val ego = Ego.selected(ctx)
        val scene = EgoScene(ctx, info.loadIcon(ctx.packageManager), ego, prefs.getBoolean("egoMotion", true))
        column.addView(scene, -1, dp(230))
        line(ego.title.uppercase() + "   /   " + ego.callout, 13f, ego.accent, 0)
        line("$label can wait.", 28f, "#FFFFFF", 4)
        line(if (focus != null) "Back to " + focus.title + ". One step at a time."
            else "You chose to keep this app blocked even outside focus time.", 16f, "#CDC9EB", 14)
        column.addView(Button(ctx).apply {
            text = "Go to Home"
            isAllCaps = false
            textSize = 17f
            typeface = Typeface.DEFAULT_BOLD
            setTextColor(Color.parseColor("#191638"))
            background = GradientDrawable().apply {
                cornerRadius = dp(28).toFloat()
                setColor(Color.parseColor("#79EFCD"))
            }
            setOnClickListener { home() }
        }, LinearLayout.LayoutParams(-1, dp(56)).apply { topMargin = dp(36) })
        return FrameLayout(ctx).apply {
            setBackgroundColor(Color.parseColor("#191638"))
            isClickable = true
            val content = ScrollView(ctx).apply {
                isFillViewport = true
                overScrollMode = View.OVER_SCROLL_NEVER
                addView(column)
            }
            addView(content, -1, -1)
            setOnApplyWindowInsetsListener { _, insets ->
                if (Build.VERSION.SDK_INT >= 30) {
                    val safe = insets.getInsetsIgnoringVisibility(
                        WindowInsets.Type.systemBars() or WindowInsets.Type.displayCutout())
                    content.setPadding(safe.left, safe.top, safe.right, safe.bottom)
                } else {
                    @Suppress("DEPRECATION")
                    content.setPadding(insets.systemWindowInsetLeft, insets.systemWindowInsetTop,
                        insets.systemWindowInsetRight, insets.systemWindowInsetBottom)
                }
                insets
            }
        }
    }
}
