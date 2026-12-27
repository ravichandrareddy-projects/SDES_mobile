package com.sdes.focus.sdes_companion

import android.app.Activity
import android.app.Dialog
import android.content.Context
import android.graphics.Color
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.view.Gravity
import android.view.View
import android.view.WindowInsets
import android.widget.*

internal enum class Ego(val title: String, val move: String, val callout: String, val accent: String, val sceneId: String? = null) {
    REAPER("Reaper 2D", "Triple scythe", "CUT THE NOISE", "#79EFCD"),
    KITSUNE("Kitsune", "Star volley", "STAY SHARP", "#FFB77E"),
    VOLT("Volt", "Chain lightning", "POWER THROUGH", "#7CDAFF"),
    NOVA("Nova", "Orbit burst", "KEEP YOUR AIM", "#FF9FCE"),
    ASTRA("Astra 3D", "Crescent strike", "STAY ON COURSE", "#87F8F1", "astra"),
    REAPER_3D("Reaper 3D", "Soul harvest", "CUT THE NOISE", "#84FFD2", "reaper"),
    KITSUNE_3D("Kitsune 3D", "Foxfire volley", "STAY SHARP", "#FFB77E", "kitsune"),
    VOLT_3D("Volt 3D", "Arc discharge", "POWER THROUGH", "#7CDAFF", "volt"),
    NOVA_3D("Nova 3D", "Gravity well", "KEEP YOUR AIM", "#FF9FCE", "nova");

    companion object {
        fun selected(ctx: Context): Ego {
            val name = FocusScheduler.prefs(ctx).getString("ego", null)
            return values().firstOrNull { it.name == name } ?: REAPER
        }
    }
}

// The preview uses the same renderer as a block, without activating a focus window.
internal object EgoPicker {
    fun show(activity: Activity, preview: Set<String>? = null) {
        val prefs = FocusScheduler.prefs(activity)
        var chosen = Ego.selected(activity)
        val dialog = Dialog(activity, android.R.style.Theme_Material_NoActionBar)
        val ctx = dialog.context
        fun dp(n: Int) = (n * ctx.resources.displayMetrics.density).toInt()
        fun pill(color: String) = GradientDrawable().apply {
            setColor(Color.parseColor(color))
            cornerRadius = dp(20).toFloat()
        }
        val column = LinearLayout(ctx).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER
            setPadding(dp(20), dp(18), dp(20), dp(22))
        }
        fun label(size: Float, caption: String) = TextView(ctx).apply {
            text = caption
            textSize = size
            gravity = Gravity.CENTER
            typeface = Typeface.DEFAULT_BOLD
            setTextColor(Color.WHITE)
            column.addView(this, -1, -2)
        }
        fun button(title: String) = Button(ctx).apply {
            text = title
            isAllCaps = false
            textSize = 15f
            typeface = Typeface.DEFAULT_BOLD
            setTextColor(Color.WHITE)
            background = pill("#302951")
            setPadding(dp(6),dp(8),dp(6),dp(8))
        }
        label(26f, if (preview == null) "Ego" else "Shop preview")
        label(14f, if (preview == null) "Choose your focus guardian" else "Try any guardian for free").setTextColor(Color.parseColor("#CBC6E9"))
        val scene = EgoStage(ctx, activity.applicationInfo.loadIcon(activity.packageManager),
            chosen, prefs.getBoolean("egoMotion", true))
        if (preview != null) scene.effects = preview
        column.addView(scene, -1, dp(215))
        val move = label(17f, "")
        val replay = button("Replay attack").apply {
            background = null
            setOnClickListener { scene.play() }
        }
        column.addView(replay)
        val options = mutableMapOf<Ego, Button>()
        val save = button(if (preview == null) "Save" else "Done")
        val motion = Switch(ctx).apply {
            text = "Animate on block"
            textSize = 16f
            setTextColor(Color.WHITE)
            isChecked = scene.motion
            setPadding(dp(6), dp(14), dp(6), dp(14))
        }
        fun update() {
            move.text = chosen.title + "   ·   " + chosen.move
            move.setTextColor(Color.parseColor(chosen.accent))
            replay.visibility = if (motion.isChecked && scene.motionAllowed()) View.VISIBLE else View.GONE
            save.background = pill(chosen.accent)
            save.setTextColor(Color.parseColor("#191638"))
            for ((ego, view) in options) {
                view.isSelected = ego == chosen
                view.text = if (view.isSelected) "✓ " + ego.title else ego.title
                view.background = pill(if (view.isSelected) ego.accent else "#302951")
                view.setTextColor(if (view.isSelected) Color.parseColor("#191638") else Color.WHITE)
            }
            scene.ego = chosen
            scene.motion = motion.isChecked
            scene.play()
        }
        fun row() = LinearLayout(ctx).also { column.addView(it, -1, -2) }
        fun cell() = LinearLayout.LayoutParams(0, -2, 1f).apply { setMargins(dp(4),dp(4),dp(4),dp(4)) }
        val dimensions = row()
        val two = button("2D")
        val three = button("3D")
        dimensions.addView(two, cell())
        dimensions.addView(three, cell())
        val optionRows = mutableListOf<Pair<Boolean,View>>()
        fun showGroup(spatial: Boolean) {
            optionRows.forEach { (group, view) -> view.visibility = if (group == spatial) View.VISIBLE else View.GONE }
            for ((item, active) in listOf(two to !spatial, three to spatial)) {
                item.background = pill(if (active) "#6551BC" else "#221F43")
                item.isSelected = active
            }
        }
        two.setOnClickListener { showGroup(false) }
        three.setOnClickListener { showGroup(true) }
        for (spatial in listOf(false,true)) for (pair in Ego.values().filter { (it.sceneId != null) == spatial }.chunked(2)) {
            val line = row()
            optionRows.add(spatial to line)
            for (ego in pair) {
                val item = button(ego.title)
                options[ego] = item
                item.setOnClickListener { chosen = ego; update() }
                line.addView(item, cell())
            }
        }
        showGroup(chosen.sceneId != null)
        column.addView(motion, -1, -2)
        motion.setOnCheckedChangeListener { _, _ -> update() }
        val controls = row()
        if (preview == null) controls.addView(button("Cancel").apply { setOnClickListener { dialog.dismiss() } }, cell())
        controls.addView(save, cell())
        save.setOnClickListener {
            if (preview == null) prefs.edit().putString("ego", chosen.name).putBoolean("egoMotion", motion.isChecked).apply()
            dialog.dismiss()
        }
        dialog.setContentView(ScrollView(ctx).apply {
            isFillViewport = true
            setBackgroundColor(Color.parseColor("#191638"))
            addView(column)
            if (android.os.Build.VERSION.SDK_INT >= 30) {
                setOnApplyWindowInsetsListener { _, insets ->
                    val safe = insets.getInsets(WindowInsets.Type.systemBars() or WindowInsets.Type.displayCutout())
                    setPadding(safe.left, safe.top, safe.right, safe.bottom)
                    insets
                }
            }
        })
        update()
        dialog.show()
    }
}
