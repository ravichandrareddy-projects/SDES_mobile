package com.sdes.focus.sdes_companion

import android.content.Context
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.Canvas
import android.telecom.TelecomManager
import java.io.ByteArrayOutputStream

internal class AppCatalog(private val context: Context) {
    private val pm = context.packageManager
    private val home = pm.resolveActivity(Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_HOME), 0)
        ?.activityInfo?.packageName
    private val dialer = context.getSystemService(TelecomManager::class.java)?.defaultDialerPackage

    fun exempt(pkg: String) = pkg == context.packageName || pkg == home || pkg == dialer ||
        pkg == "android" || pkg == "com.android.systemui" || pkg == "com.android.settings" ||
        pkg.contains("dialer") || pkg.contains("telecom") || pkg.contains("incallui") ||
        pkg.contains("permissioncontroller") || pkg.contains("packageinstaller") ||
        pkg.contains("inputmethod") || pkg.contains("keyboard") || pkg.contains("launcher")

    fun list(): List<Map<String, Any?>> {
        val intent = Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_LAUNCHER)
        return pm.queryIntentActivities(intent, 0)
            .map { it.activityInfo.applicationInfo }
            .distinctBy { it.packageName }
            .filterNot { exempt(it.packageName) }
            .map { app ->
                val icon = runCatching {
                    val bitmap = Bitmap.createBitmap(80, 80, Bitmap.Config.ARGB_8888)
                    app.loadIcon(pm).apply {
                        setBounds(0, 0, 80, 80)
                        draw(Canvas(bitmap))
                    }
                    val out = ByteArrayOutputStream()
                    bitmap.compress(Bitmap.CompressFormat.PNG, 100, out)
                    bitmap.recycle()
                    out.toByteArray()
                }.getOrNull()
                mapOf("name" to app.loadLabel(pm).toString(), "package" to app.packageName, "icon" to icon)
            }
    }
}
