package com.sdes.focus.sdes_companion

import android.content.Context
import android.graphics.Color
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.os.Build
import android.view.*
import android.widget.*
import android.window.OnBackInvokedCallback
import android.window.OnBackInvokedDispatcher

internal data class ShieldMessage(val cue: String, val title: String, val detail: String) {
    companion object {
        fun forAttack(app: String, goal: String?, always: Boolean, finished: Boolean): ShieldMessage {
            val target = goal?.trim()?.takeIf { it.isNotEmpty() }
            return when {
                target == null -> ShieldMessage("APP SHIELD", "$app can wait.",
                    "This app stays blocked outside focus time.")
                !finished -> ShieldMessage("FOCUS ACTIVE", "$app can wait.", target)
                else -> ShieldMessage("BACK TO YOUR SESSION", target,
                    if (always) "$app is always blocked." else "$app can wait.")
            }
        }
    }
}

internal object ShieldView {
    fun create(ctx: Context, pkg: String, focus: FocusWindow?, always: Boolean, home: () -> Unit): View {
        fun dp(n: Int) = (n * ctx.resources.displayMetrics.density).toInt()
        val info = ctx.packageManager.getApplicationInfo(pkg, 0)
        val label = info.loadLabel(ctx.packageManager).toString()
        val until = focus?.let { android.text.format.DateFormat.getTimeFormat(ctx).format(java.util.Date(it.end)) }
        val ego = Ego.selected(ctx)
        val motion = FocusScheduler.prefs(ctx).getBoolean("egoMotion", true)
        val column = LinearLayout(ctx).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER
            setPadding(dp(18), dp(16), dp(18), dp(16))
        }
        fun line(size: Float, color: String, space: Int = 0) = TextView(ctx).apply {
            gravity = Gravity.CENTER
            textSize = size
            setTextColor(Color.parseColor(color))
            if (size != 16f) typeface = Typeface.DEFAULT_BOLD
            setPadding(0, dp(space), 0, 0)
            column.addView(this, -1, -2)
        }
        line(13f, "#CDC9EB").text = if (until != null) "FOCUS  ·  UNTIL $until" else "ALWAYS BLOCKED"
        val cue = line(12f, ego.accent, 12).apply { letterSpacing = .13f }
        val title = line(32f, "#FFFFFF", 5).apply {
            accessibilityLiveRegion = View.ACCESSIBILITY_LIVE_REGION_POLITE
        }
        val detail = line(16f, "#CDC9EB", 8)
        fun showMessage(finished: Boolean) {
            val msg = ShieldMessage.forAttack(label, focus?.title, always, finished)
            cue.text = msg.cue
            title.text = msg.title
            detail.text = msg.detail
        }
        showMessage(false)
        var attacking = false
        val stage = EgoStage(ctx, info.loadIcon(ctx.packageManager), ego, motion) { finished ->
            title.animate().cancel()
            title.alpha = 1f
            title.translationY = 0f
            showMessage(finished)
            if (finished && attacking && focus != null) {
                title.alpha = 0f
                title.translationY = dp(12).toFloat()
                title.animate().alpha(1f).translationY(0f).setDuration(280).start()
            }
            attacking = !finished
        }
        val sceneHeight = (ctx.resources.configuration.screenHeightDp * .37f).toInt().coerceIn(186, 330)
        column.addView(stage, 1, LinearLayout.LayoutParams(-1, dp(sceneHeight)).apply { topMargin = dp(16) })
        line(12f, ego.accent, 24).text = ego.title.uppercase() + "   /   " + ego.callout

        val content = object : LinearLayout(ctx) {
            override fun dispatchKeyEvent(event: KeyEvent): Boolean {
                if (event.keyCode != KeyEvent.KEYCODE_BACK) return super.dispatchKeyEvent(event)
                if (event.action == KeyEvent.ACTION_UP && !event.isCanceled) home()
                return true
            }
        }
        content.orientation = LinearLayout.VERTICAL
        content.setBackgroundColor(Color.parseColor("#191638"))
        content.isClickable = true
        val scroll = ScrollView(ctx).apply {
            isFillViewport = true
            overScrollMode = View.OVER_SCROLL_NEVER
            addView(column)
        }
        content.addView(scroll, LinearLayout.LayoutParams(-1, 0, 1f))
        content.addView(Button(ctx).apply {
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
        }, LinearLayout.LayoutParams(-1, dp(56)).apply { setMargins(dp(24), dp(8), dp(24), dp(24)) })
        content.setOnApplyWindowInsetsListener { _, insets ->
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
        if (Build.VERSION.SDK_INT >= 33) {
            val back = OnBackInvokedCallback { home() }
            content.addOnAttachStateChangeListener(object : View.OnAttachStateChangeListener {
                private var dispatcher: OnBackInvokedDispatcher? = null
                override fun onViewAttachedToWindow(v: View) {
                    dispatcher = v.findOnBackInvokedDispatcher()
                    dispatcher?.registerOnBackInvokedCallback(OnBackInvokedDispatcher.PRIORITY_DEFAULT, back)
                }
                override fun onViewDetachedFromWindow(v: View) {
                    dispatcher?.unregisterOnBackInvokedCallback(back)
                    dispatcher = null
                }
            })
        }
        return content
    }
}
