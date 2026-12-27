package com.sdes.focus.sdes_companion

import android.animation.ValueAnimator
import android.content.Context
import android.graphics.*
import android.graphics.drawable.Drawable
import android.os.Build
import android.view.View
import android.view.animation.LinearInterpolator
import kotlin.math.min
import kotlin.math.sin

internal class EgoScene(ctx: Context, private val icon: Drawable, var ego: Ego, var motion: Boolean) : View(ctx) {
    private val ink = Paint(Paint.ANTI_ALIAS_FLAG).apply { strokeCap = Paint.Cap.ROUND }
    private val dark = 0xff15132f.toInt()
    private val bone = 0xfffaf6e7.toInt()
    private val colors = Ego.values().map { Color.parseColor(it.accent) }
    private val mint get() = colors[ego.ordinal]
    var effects: Set<String> = FocusScheduler.prefs(ctx).getStringSet("egoEffects", null) ?: emptySet()
    private val tiara = Path().apply {
        moveTo(-22f,-19f); lineTo(-9f,-11f); lineTo(0f,-25f)
        lineTo(9f,-11f); lineTo(22f,-19f); lineTo(17f,0f)
        lineTo(-17f,0f); close()
    }
    private var t = 1f
    private val animation = ValueAnimator.ofFloat(0f, 1f).apply {
        duration = 2250
        interpolator = LinearInterpolator()
        addUpdateListener { t = it.animatedValue as Float; invalidate() }
    }

    init {
        icon.setBounds(-36, -36, 36, 36)
        setOnClickListener { if (!animation.isRunning) play() }
    }

    fun canAnimate() = Build.VERSION.SDK_INT < 26 || ValueAnimator.areAnimatorsEnabled()

    fun play() {
        animation.cancel()
        isClickable = motion && canAnimate()
        contentDescription = ego.title + if (isClickable) ". Tap to replay " + ego.move else ""
        t = if (isClickable) 0f else 1f
        if (isClickable && isAttachedToWindow) animation.start()
        invalidate()
    }

    override fun onAttachedToWindow() {
        super.onAttachedToWindow()
        play()
    }
    override fun onDetachedFromWindow() {
        animation.cancel()
        super.onDetachedFromWindow()
    }

    private fun ease(start: Float, end: Float): Float {
        val f = ((t-start)/(end-start)).coerceIn(0f,1f)
        return f*f*(3f-2f*f)
    }

    override fun onDraw(c: Canvas) {
        val unit = min(width / 300f, height / 220f)
        c.translate(width / 2f, height / 2f)
        c.scale(unit, unit)
        ink.color = 0xff292451.toInt()
        c.drawCircle(0f, 0f, 98f, ink)
        val enter = ease(0f,.22f)
        val swing = ease(.21f,.38f) - ease(.42f,.59f) + ease(.64f,.83f)
        val split = ease(.734f,.99f)
        val hit = when {
            t < .30f -> 0f
            t < .51f -> 1f - ease(.30f,.44f)
            t < .734f -> 1f - ease(.51f,.65f)
            else -> 1f - ease(.734f,.99f)
        }
        for (i in halves.indices) {
            val side = i * 2 - 1
            c.save()
            c.translate(71f + split * 13 * side + hit*7, -7f + split * 23 * side)
            c.rotate(-14 * side * split + hit*9)
            c.scale(1f - hit*.12f, 1f - hit*.12f)
            c.clipPath(halves[i])
            icon.draw(c)
            c.restore()
        }

        c.saveLayerAlpha(-150f,-110f,150f,110f,(255*enter).toInt())
        val size = .28f + .72f*enter
        c.scale(size,size,-60f,62f)
        c.translate(8f*hit, 28f*(1-enter) - 5f*hit)
        c.save()
        c.rotate(-7f + swing * 12f, -54f, 66f)
        if (ego == Ego.REAPER) skeleton(c) else guardian(c)
        if ("crown" in effects) {
            c.save()
            c.translate(-59f, if (ego == Ego.NOVA) -73f else -66f)
            ink.color = 0xffffc14c.toInt()
            c.drawPath(tiara, ink)
            ink.color = Color.WHITE
            c.drawCircle(0f,-10f,3f,ink)
            c.restore()
        }
        c.restore()
        when(ego) {
            Ego.REAPER -> scythe(c, swing)
            Ego.KITSUNE -> stars(c)
            Ego.VOLT -> lightning(c)
            Ego.NOVA -> orbit(c)
        }
        c.restore()
        if ("sparks" in effects && enter > 0f) {
            c.save()
            c.translate(-14f, 38f)
            ink.color = 0xffffcf65.toInt()
            ink.strokeWidth = 2.5f
            for (i in 0..6) {
                c.save()
                c.rotate(-100f + swing * 67f + i*9f)
                val r = 85f + (i%3)*9f
                val arm = (2f + 4f*hit + i*.35f)*enter
                ink.alpha = ((90 + 24*i)*enter).toInt()
                c.drawLine(r-arm,0f,r+arm,0f,ink)
                c.drawLine(r,-arm,r,arm,ink)
                c.restore()
            }
            c.restore()
        }
        if ("rift" in effects && split > 0f) {
            c.save()
            c.translate(71f, -7f)
            c.rotate(38f)
            val length = 63f * ease(.76f,.86f)
            ink.color = 0xffb690ff.toInt()
            ink.strokeWidth = 3f + 9f * (1f-split)
            c.drawLine(-length,0f,length,0f,ink)
            ink.color = Color.WHITE
            ink.strokeWidth = 1.5f
            c.drawLine(-length,0f,length,0f,ink)
            c.restore()
        }
        if (hit > 0f) {
            c.save()
            c.translate(71f, -7f)
            ink.color = mint
            ink.alpha = (255 * hit).toInt()
            ink.strokeWidth = 4f
            c.rotate(if (t >= .51f && t < .734f) 34f else -34f)
            c.drawLine(-51f,0f,54f,0f,ink)
            for (i in 0..7) {
                c.rotate(45f)
                c.drawLine(58f-26*hit,0f,60f-11*hit,0f,ink)
            }
            c.restore()
        }
    }

    private fun skeleton(c: Canvas) {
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
    }

    private fun scythe(c: Canvas, swing: Float) {
        c.save()
        c.translate(-14f, 38f)
        c.rotate(-75f - 24f*ease(.06f,.21f) + 106f*swing - 14f*ease(.83f,1f))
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
    }

    private fun guardian(c: Canvas) {
        ink.color = when(ego) {
            Ego.KITSUNE -> 0xffc64e41.toInt()
            Ego.VOLT -> 0xff3467bb.toInt()
            else -> 0xffad55b6.toInt()
        }
        c.drawPath(cloak,ink)
        if (ego == Ego.KITSUNE) {
            c.drawPath(ears,ink)
            ink.color = bone
            c.drawRoundRect(-105f,-53f,-10f,19f,38f,38f,ink)
            ink.color = 0xffd55538.toInt()
            ink.strokeWidth = 6f
            for (s in -1..1 step 2) {
                c.drawLine(-55f+36*s,-8f,-55f+24*s,-3f,ink)
                c.drawLine(-55f+30*s,2f,-55f+22*s,5f,ink)
            }
            ink.color = dark
            c.drawCircle(-55f,5f,5f,ink)
        } else if (ego == Ego.VOLT) {
            ink.strokeWidth = 7f
            c.drawLine(-60f,-51f,-60f,-74f,ink)
            c.drawRoundRect(-111f,-43f,-4f,4f,12f,12f,ink)
            ink.color = mint
            c.drawCircle(-60f,-77f,8f,ink)
            c.drawRoundRect(-103f,-59f,-12f,16f,20f,20f,ink)
            ink.color = dark
            c.drawRoundRect(-94f,-44f,-18f,0f,14f,14f,ink)
        } else {
            c.drawCircle(-58f,-17f,47f,ink)
            ink.color = dark
            c.drawOval(-96f,-46f,-15f,13f,ink)
            ink.color = 0xff8844a7.toInt()
            c.drawPath(hat,ink)
            ink.color = mint
            c.drawOval(-119f,-59f,0f,-42f,ink)
            c.drawCircle(-47f,-64f,6f,ink)
        }
        ink.color = if (ego == Ego.KITSUNE) dark else mint
        ink.strokeWidth = 6f
        for(s in -1..1 step 2) c.drawLine(-55f+10*s,-14f,-55f+26*s,-22f,ink)
        ink.color = mint
        c.drawRoundRect(-90f,17f,-21f,31f,7f,7f,ink)
        c.drawCircle(-22f,41f,12f,ink)
        ink.color = dark
        c.drawCircle(-22f,41f,6f,ink)
    }

    private fun stars(c: Canvas) {
        for (i in 0..2) {
            val start = .15f + .215f*i
            val f = ease(start,start+.155f)
            if (t < start || f == 1f) continue
            c.save()
            c.translate(-20f+92*f,39f-46*f + (if(i==1) 22 else -42)*sin(f*3.14159f))
            c.rotate(f*480)
            ink.color = mint
            c.drawPath(star,ink)
            ink.color = dark
            c.drawCircle(0f,0f,5f,ink)
            c.restore()
        }
    }

    private fun lightning(c: Canvas) {
        if (t !in .23f..0.82f) return
        val x = (t*95).toInt()%5*3f
        ink.color = mint
        ink.strokeWidth = 7f
        c.drawLine(-19f,41f,28f,1f+x,ink)
        c.drawLine(28f,1f+x,20f,31f+x,ink)
        c.drawLine(20f,31f+x,73f,-8f,ink)
        ink.color = Color.WHITE
        ink.strokeWidth = 2f
        c.drawLine(17f,14f+x,45f,-40f+x,ink)
    }

    private fun orbit(c: Canvas) {
        if(t !in .15f..0.92f) return
        c.save()
        c.translate(71f,-7f)
        c.rotate(540*t)
        ink.color = mint
        val r = 52f*(1f-ease(.69f,.88f))
        for(i in 0..5) {
            c.rotate(60f)
            c.drawCircle(r,0f,9f,ink)
            c.drawCircle(r-4,-12f,4f,ink)
        }
        c.restore()
    }

    private val ears = Path().apply {
        moveTo(-99f,-24f); lineTo(-105f,-82f); lineTo(-57f,-47f)
        lineTo(-11f,-82f); lineTo(-16f,-24f); close()
    }
    private val hat = Path().apply {
        moveTo(-102f,-49f); lineTo(-57f,-99f); lineTo(-27f,-92f)
        lineTo(-45f,-86f); lineTo(-10f,-49f); close()
    }
    private val star = Path().apply {
        moveTo(0f,-21f); lineTo(6f,-6f); lineTo(21f,0f); lineTo(6f,6f)
        lineTo(0f,21f); lineTo(-6f,6f); lineTo(-21f,0f); lineTo(-6f,-6f); close()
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
