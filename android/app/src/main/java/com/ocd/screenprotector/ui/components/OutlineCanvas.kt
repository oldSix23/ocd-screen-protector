package com.ocd.screenprotector.ui.components

import android.graphics.DashPathEffect
import android.graphics.Paint
import android.graphics.Path
import android.graphics.RectF
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.drawscope.drawIntoCanvas
import androidx.compose.ui.graphics.nativeCanvas
import androidx.compose.ui.graphics.toArgb
import com.ocd.screenprotector.core.ScreenGeometry

/**
 * 真·物理像素级对位轮廓画布：
 * - 纯黑 OLED 背景
 * - 紧贴屏幕物理边缘的四角精确圆角边框
 * - 可选中心对齐十字虚线（无黑边/水凝软膜居中对齐）
 * - Android 12+ 直接描边 `DisplayCutout.getCutoutPath()` 真实挖孔/药丸/水滴路径
 */
@Composable
fun OutlineCanvas(
    geometry: ScreenGeometry,
    lineColor: Color,
    lineWidthPx: Int,
    insetOffsetPx: Int,
    manualCornerRadiusPx: Float?,
    showOutline: Boolean,
    showCenterAxis: Boolean = false,
    modifier: Modifier = Modifier
) {
    Canvas(modifier = modifier.fillMaxSize()) {
        drawRect(color = Color.Black)
        if (!showOutline) return@Canvas

        val strokePx = lineWidthPx.coerceAtLeast(1).toFloat()
        val inset = insetOffsetPx.coerceAtLeast(0).toFloat() + strokePx / 2f

        val tl = ((manualCornerRadiusPx ?: geometry.topLeftRadiusPx) - inset).coerceAtLeast(0f)
        val tr = ((manualCornerRadiusPx ?: geometry.topRightRadiusPx) - inset).coerceAtLeast(0f)
        val br = ((manualCornerRadiusPx ?: geometry.bottomRightRadiusPx) - inset).coerceAtLeast(0f)
        val bl = ((manualCornerRadiusPx ?: geometry.bottomLeftRadiusPx) - inset).coerceAtLeast(0f)

        val paint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = lineColor.toArgb()
            style = Paint.Style.STROKE
            strokeWidth = strokePx
            strokeCap = Paint.Cap.ROUND
            strokeJoin = Paint.Join.ROUND
        }

        drawIntoCanvas { canvas ->
            val native = canvas.nativeCanvas

            // 1. 屏幕外圈四角精确圆角轮廓
            val rect = RectF(inset, inset, size.width - inset, size.height - inset)
            val radii = floatArrayOf(tl, tl, tr, tr, br, br, bl, bl)
            val borderPath = Path().apply {
                addRoundRect(rect, radii, Path.Direction.CW)
            }
            native.drawPath(borderPath, paint)

            // 2. 可选中心对齐十字虚线
            if (showCenterAxis) {
                val dashLen = 6f * geometry.density
                val axisPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                    color = lineColor.copy(alpha = 0.34f).toArgb()
                    style = Paint.Style.STROKE
                    strokeWidth = 1f
                    pathEffect = DashPathEffect(floatArrayOf(dashLen, dashLen), 0f)
                }
                val midX = size.width / 2f
                val midY = size.height / 2f
                native.drawLine(midX, 0f, midX, size.height, axisPaint)
                native.drawLine(0f, midY, size.width, midY, axisPaint)
            }

            // 3. 顶部挖孔 / 药丸 / 水滴精确轮廓
            val hwCutoutPath = geometry.cutoutPath
            if (hwCutoutPath != null) {
                native.drawPath(hwCutoutPath, paint)
            } else if (geometry.cutoutRects.isNotEmpty()) {
                for (r in geometry.cutoutRects) {
                    val rf = RectF(
                        r.left.toFloat(),
                        r.top.toFloat(),
                        r.right.toFloat(),
                        r.bottom.toFloat()
                    )
                    val rx = (rf.width().coerceAtMost(rf.height()) / 2f).coerceAtLeast(4f)
                    native.drawRoundRect(rf, rx, rx, paint)
                }
            }
        }
    }
}
