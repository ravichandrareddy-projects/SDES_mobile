package com.sdes.focus.sdes_companion

import android.animation.ValueAnimator
import android.content.Context
import android.graphics.*
import android.graphics.drawable.GradientDrawable
import android.graphics.drawable.Drawable
import android.os.Build
import android.view.Gravity
import android.view.View
import android.widget.*
import kotlin.math.min

internal object ShieldView {
    fun create(ctx: Context, pkg: String, focus: FocusWindow?, home: () -> Unit): View {
        fun dp(n: Int) = (n * ctx.resources.displayMetrics.density).toInt()
        val info = ctx.packageManager.getApplicationInfo(pkg, 0)
        val label = info.loadLabel(ctx.packageManager)
        val until = focus?.let { android.text.format.DateFormat.getTimeFormat(ctx).format(java.util.Date(it.end)) }
        val column = LinearLayout(ctx).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER
            setPadding(dp(28), dp(48), dp(28), dp(48))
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
        column.addView(CutScene(ctx, info.loadIcon(ctx.packageManager)), -1, dp(230))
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
        return ScrollView(ctx).apply {
            isFillViewport = true
            setBackgroundColor(Color.parseColor("#191638"))
            addView(column)
        }
    }
}

// Vector mascot and two independently clipped halves of the actual app icon.
private class CutScene(ctx: Context, val icon: Drawable) : View(ctx) {
    private val ink = Paint(Paint.ANTI_ALIAS_FLAG)
    private var phase = 1f
    private val animation = ValueAnimator.ofFloat(0f, 1f).apply {
        duration = 1250
        addUpdateListener {
            phase = it.animatedValue as Float
            invalidate()
        }
    }

    override fun onAttachedToWindow() {
        super.onAttachedToWindow()
        if (Build.VERSION.SDK_INT < 26 || ValueAnimator.areAnimatorsEnabled()) animation.start()
    }

    override fun onDetachedFromWindow() {
        animation.cancel()
        super.onDetachedFromWindow()
    }

    override fun onDraw(c: Canvas) {
        val scale = min(width / 300f, height / 220f)
        c.translate(width / 2f, height / 2f)
        c.scale(scale, scale)
        ink.color = 0xff292451.toInt()
        c.drawCircle(0f, 0f, 98f, ink)
        val strike = ((phase - .24f) / .44f).coerceIn(0f, 1f)
        val split = ((phase - .48f) / .42f).coerceIn(0f, 1f)
        val dark = 0xff15132f.toInt()
        val mint = 0xff78f5d3.toInt()
        val bone = 0xfffaf6e7.toInt()
        ink.strokeCap = Paint.Cap.ROUND
        c.save()
        c.rotate(-7f + strike * 12f, -54f, 66f)
        ink.color = 0xff7152df.toInt()
        c.drawPath(cloak, ink)
        ink.color = dark
        c.drawOval(-84f, 10f, -30f, 74f, ink)
        ink.color = bone
        ink.strokeWidth = 4f
        for (i in 0..2) {
            val y = 34f + 10f * i
            c.drawLine(-71f + i * 2, y, -57f, y + 5, ink)
            c.drawLine(-43f - i * 2, y, -57f, y + 5, ink)
        }
        ink.color = 0xffa58aff.toInt()
        c.drawRoundRect(-111f, -72f, -8f, 26f, 49f, 49f, ink)
        ink.color = dark
        c.drawOval(-97f, -56f, -13f, 25f, ink)
        ink.color = bone
        c.drawOval(-86f, -48f, -22f, 5f, ink)
        c.drawRoundRect(-72f, -9f, -36f, 15f, 7f, 7f, ink)
        ink.color = dark
        ink.strokeWidth = 3f
        for (x in -62..-46 step 8) c.drawLine(x.toFloat(), 9f, x.toFloat(), 16f, ink)
        c.drawCircle(-54f, -1f, 3f, ink)
        for (side in -1..1 step 2) {
            val x = -54f + side * 15
            ink.color = dark
            c.drawCircle(x, -17f, 11f, ink)
            ink.color = mint
            c.drawLine(x - side * 4, -15f, x + side * 5, -19f, ink)
        }
        c.restore()
        icon.setBounds(-36, -36, 36, 36)
        for (i in halves.indices) {
            val side = i * 2 - 1
            c.save()
            c.translate(71f + split * 13 * side, -7f + split * 23 * side)
            c.rotate(-14 * side * split)
            c.clipPath(halves[i])
            icon.draw(c)
            c.restore()
        }
        // Pivot the crescent through the icon, then settle below it.
        c.save()
        c.translate(-14f, 38f)
        c.rotate(-80f - 18f * (phase / .24f).coerceAtMost(1f) + 102f * strike - 15f * ((phase - .68f) / .32f).coerceIn(0f, 1f))
        ink.color = dark
        ink.strokeWidth = 10f
        c.drawLine(-30f, 0f, 119f, 0f, ink)
        ink.color = 0xffb8a6ff.toInt()
        ink.strokeWidth = 5f
        c.drawLine(-30f, 0f, 119f, 0f, ink)
        ink.color = mint
        c.drawPath(blade, ink)
        ink.color = Color.WHITE
        c.drawPath(edge, ink)
        ink.color = dark
        c.drawCircle(112f, 0f, 5f, ink)
        ink.color = bone
        ink.strokeWidth = 6f
        for (x in -7..7 step 7) c.drawLine(x.toFloat(), -6f, x.toFloat(), 5f, ink)
        c.restore()
        if (split > 0 && split < 1) {
            ink.color = mint
            ink.alpha = (255 * (1 - split)).toInt()
            ink.strokeWidth = 4f
            c.drawLine(23f, 25f, 123f, -42f, ink)
            c.save()
            c.translate(71f, -7f)
            for (i in 0..7) {
                c.rotate(45f)
                c.drawLine(33f + 26 * split, 0f, 50f + 15 * split, 0f, ink)
            }
            c.restore()
        }
    }

    private val halves = Array(2) { i ->
        Path().apply {
            val y = if (i == 0) -80f else 80f
            moveTo(-60f, 40f)
            lineTo(60f, -40f)
            lineTo(60f, y)
            lineTo(-60f, y)
            close()
        }
    }
    private val cloak = Path().apply {
        moveTo(-91f, -25f)
        quadTo(-88f, 55f, -126f, 73f)
        lineTo(-83f, 70f)
        lineTo(-91f, 87f)
        quadTo(-48f, 82f, -14f, 70f)
        lineTo(-31f, -18f)
        close()
    }
    private val blade = Path().apply {
        moveTo(103f, -10f)
        quadTo(110f, 31f, 54f, 67f)
        quadTo(132f, 44f, 122f, -9f)
        close()
    }
    private val edge = Path().apply {
        moveTo(109f, 8f)
        quadTo(106f, 38f, 54f, 67f)
        quadTo(113f, 42f, 109f, 8f)
    }
}
