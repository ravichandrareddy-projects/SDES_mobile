package com.sdes.focus.sdes_companion

import android.animation.ValueAnimator
import android.annotation.SuppressLint
import android.content.Context
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.drawable.Drawable
import android.os.Build
import android.util.Base64
import android.view.Gravity
import android.view.View
import android.webkit.*
import android.widget.FrameLayout
import android.widget.ImageView
import java.io.ByteArrayOutputStream

/** The Android shield owns every control and all schedule text. Only artwork lives here. */
internal class EgoStage(
    ctx: Context, private val icon: Drawable, initialEgo: Ego, var motion: Boolean,
    private val onFinish: (Boolean) -> Unit = {}
) : FrameLayout(ctx) {
    var effects = FocusScheduler.prefs(ctx).getStringSet("egoEffects", null)?.toSet() ?: emptySet()
    // Switching between two 3D choices must also discard the previous rig.
    var ego: Ego = initialEgo
        set(value) {
            if (field == value) return
            releaseWeb()
            failed = false
            field = value
        }

    private var web: WebView? = null
    private var ready = false
    private var failed = false
    private var drawing: EgoScene? = null
    private var finished = false
    private val timeout = Runnable { fallback() }
    private val load = Runnable {
        if (isAttachedToWindow && ego.sceneId != null && !failed && web == null) {
            try { loadScene() } catch (_: Exception) { fallback() }
        }
    }

    init {
        setOnClickListener { if (finished) play() }
    }

    fun motionAllowed() = Build.VERSION.SDK_INT < 26 || ValueAnimator.areAnimatorsEnabled()
    private val animateAttack get() = motion && motionAllowed()

    override fun onAttachedToWindow() {
        super.onAttachedToWindow()
        play()
    }

    override fun onDetachedFromWindow() {
        releaseWeb()
        super.onDetachedFromWindow()
    }

    private fun finish() {
        if (finished) return
        finished = true
        removeCallbacks(timeout)
        onFinish(true)
    }

    fun play() {
        if (!isAttachedToWindow) return
        finished = false
        isClickable = animateAttack
        contentDescription = ego.title + if (isClickable) ". Tap to replay " + ego.move else ""
        if (isClickable) onFinish(false) else finish()
        if (ego.sceneId == null || failed) {
            releaseWeb()
            showDrawing()
        } else if (ready) {
            startScene()
        } else if (web == null) {
            removeCallbacks(load)
            drawing = null
            removeAllViews()
            val size = (context.resources.displayMetrics.density * 68).toInt()
            addView(ImageView(context).apply { setImageDrawable(icon) },
                LayoutParams(size, size, Gravity.CENTER))
            // Let WindowManager paint the opaque shield before starting Chromium.
            postOnAnimation { if (isAttachedToWindow) post(load) }
        }
    }

    private fun showDrawing() {
        val selected = if (ego.sceneId != null) Ego.REAPER else ego
        val view = drawing?.takeIf { it.ego == selected } ?: run {
            removeAllViews()
            EgoScene(context, icon, selected, animateAttack, ::finish).also {
                drawing = it
                addView(it, -1, -1)
            }
        }
        view.motion = animateAttack
        view.effects = effects
        view.play()
    }

    private fun fallback() {
        if (!isAttachedToWindow || ego.sceneId == null || failed) return
        failed = true
        releaseWeb()
        showDrawing()
    }

    private fun releaseWeb() {
        removeCallbacks(load)
        removeCallbacks(timeout)
        ready = false
        val old = web ?: return
        web = null
        removeView(old)
        old.destroy()
    }

    private fun iconData(): String {
        val bmp = Bitmap.createBitmap(192, 192, Bitmap.Config.ARGB_8888)
        val bounds = icon.copyBounds()
        icon.setBounds(0, 0, 192, 192)
        icon.draw(Canvas(bmp))
        icon.bounds = bounds
        val out = ByteArrayOutputStream()
        bmp.compress(Bitmap.CompressFormat.PNG, 100, out)
        bmp.recycle()
        return Base64.encodeToString(out.toByteArray(), Base64.NO_WRAP)
    }

    // No user text, package names or URLs cross this boundary.
    private inner class Events(private val source: WebView) {
        @JavascriptInterface fun postMessage(event: String) {
            if (event != "ready" && event != "equipped" && event != "finished" && event != "failed") return
            this@EgoStage.post {
                if (source !== web || !isAttachedToWindow) return@post
                when (event) {
                    "ready" -> {
                        val crown = "crown" in effects
                        val sparks = "sparks" in effects
                        val rift = "rift" in effects
                        val data = iconData()
                        source.evaluateJavascript("window.astra.equip('data:image/png;base64,$data',$crown,$sparks,$rift)", null)
                    }
                    "equipped" -> {
                        ready = true
                        removeCallbacks(timeout)
                        source.alpha = 1f
                        if (childCount > 1) removeViewAt(1)
                        startScene()
                    }
                    "finished" -> finish()
                    "failed" -> fallback()
                }
            }
        }
    }

    private fun startScene() {
        removeCallbacks(timeout)
        if (animateAttack) postDelayed(timeout, 6500)
        web?.evaluateJavascript(if (animateAttack) "window.astra.play(true)" else "window.astra.seek(3)", null)
    }

    // All scene resources are bundled in the APK. The only bridge accepts four rendering events.
    @SuppressLint("SetJavaScriptEnabled")
    private fun loadScene() {
        val id = ego.sceneId ?: return
        if (!isHardwareAccelerated) return fallback()
        val view = WebView(context)
        web = view
        view.setBackgroundColor(Color.rgb(25, 22, 56))
        view.isFocusable = false
        view.isFocusableInTouchMode = false
        view.isLongClickable = false
        view.importantForAccessibility = View.IMPORTANT_FOR_ACCESSIBILITY_NO_HIDE_DESCENDANTS
        view.settings.apply {
            allowContentAccess = false
            allowFileAccess = false
            blockNetworkLoads = true
            javaScriptEnabled = true
        }
        view.webViewClient = object : WebViewClient() {
            override fun shouldOverrideUrlLoading(v: WebView, request: WebResourceRequest) = true
            override fun onRenderProcessGone(v: WebView, detail: RenderProcessGoneDetail): Boolean {
                if (web === v) fallback()
                return true
            }
        }
        view.addJavascriptInterface(Events(view), "Stage")
        view.alpha = 0f
        addView(view, 0, LayoutParams(-1, -1))
        postDelayed(timeout, 4800)
        view.loadUrl("file:///android_asset/flutter_assets/assets/astra/index.html#$id")
    }

    override fun onInterceptTouchEvent(event: android.view.MotionEvent) = true
}
