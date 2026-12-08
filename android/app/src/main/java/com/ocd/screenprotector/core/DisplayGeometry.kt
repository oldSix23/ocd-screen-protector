package com.ocd.screenprotector.core

import android.app.Activity
import android.graphics.Path
import android.graphics.Rect
import android.os.Build
import android.util.DisplayMetrics
import android.view.RoundedCorner
import android.view.WindowInsets

/**
 * 屏幕真实几何参数（物理分辨率 / 真实 PPI / 四角精确圆角半径 / 挖孔精确 Path）。
 */
data class ScreenGeometry(
    val widthPx: Int,
    val heightPx: Int,
    val density: Float,
    val ppi: Float,
    val topLeftRadiusPx: Float,
    val topRightRadiusPx: Float,
    val bottomRightRadiusPx: Float,
    val bottomLeftRadiusPx: Float,
    val hasHardwareCornerRadius: Boolean,
    val cutoutPath: Path?,
    val cutoutRects: List<Rect>,
    val deviceModel: String
) {
    val averageCornerRadiusPx: Float
        get() = (topLeftRadiusPx + topRightRadiusPx + bottomRightRadiusPx + bottomLeftRadiusPx) / 4f

    fun millimeters(forPhysicalPixels: Float): Float {
        return if (ppi > 0f) (forPhysicalPixels / ppi) * 25.4f else 0f
    }

    companion object {
        fun capture(activity: Activity, insets: WindowInsets?): ScreenGeometry {
            val dm = DisplayMetrics()
            val widthPx: Int
            val heightPx: Int
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                val bounds = activity.windowManager.currentWindowMetrics.bounds
                widthPx = bounds.width()
                heightPx = bounds.height()
                val resDm = activity.resources.displayMetrics
                dm.density = resDm.density
                dm.xdpi = resDm.xdpi
                dm.ydpi = resDm.ydpi
                dm.densityDpi = resDm.densityDpi
            } else {
                @Suppress("DEPRECATION")
                activity.windowManager.defaultDisplay.getRealMetrics(dm)
                widthPx = dm.widthPixels
                heightPx = dm.heightPixels
            }

            // 真实物理 PPI（部分定制 ROM 可能上报异常 xdpi，做合理区间保护）
            val rawPpi = (dm.xdpi + dm.ydpi) / 2f
            val safePpi = if (rawPpi in 120f..800f) rawPpi else dm.densityDpi.toFloat().coerceAtLeast(160f)

            var tl = 0f
            var tr = 0f
            var br = 0f
            var bl = 0f
            var hasHwRadius = false

            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S && insets != null) {
                tl = insets.getRoundedCorner(RoundedCorner.POSITION_TOP_LEFT)?.radius?.toFloat() ?: 0f
                tr = insets.getRoundedCorner(RoundedCorner.POSITION_TOP_RIGHT)?.radius?.toFloat() ?: 0f
                br = insets.getRoundedCorner(RoundedCorner.POSITION_BOTTOM_RIGHT)?.radius?.toFloat() ?: 0f
                bl = insets.getRoundedCorner(RoundedCorner.POSITION_BOTTOM_LEFT)?.radius?.toFloat() ?: 0f
                hasHwRadius = (tl + tr + br + bl) > 0f
            }

            // 老系统或个别厂商未上报圆角时，提供适度默认圆角兜底（用户可在高级微调里校准）
            if (!hasHwRadius) {
                val fallback = 24f * dm.density
                tl = fallback
                tr = fallback
                br = fallback
                bl = fallback
            }

            var path: Path? = null
            var rects: List<Rect> = emptyList()
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P && insets != null) {
                val cutout = insets.displayCutout
                if (cutout != null) {
                    rects = cutout.boundingRects
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                        path = cutout.cutoutPath
                    }
                }
            }

            return ScreenGeometry(
                widthPx = widthPx,
                heightPx = heightPx,
                density = dm.density.coerceAtLeast(1f),
                ppi = safePpi,
                topLeftRadiusPx = tl,
                topRightRadiusPx = tr,
                bottomRightRadiusPx = br,
                bottomLeftRadiusPx = bl,
                hasHardwareCornerRadius = hasHwRadius,
                cutoutPath = path,
                cutoutRects = rects,
                deviceModel = "${Build.BRAND} ${Build.MODEL}".trim()
            )
        }
    }
}
