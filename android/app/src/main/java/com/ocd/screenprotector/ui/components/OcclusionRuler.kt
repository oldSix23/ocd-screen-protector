package com.ocd.screenprotector.ui.components

import android.graphics.Paint
import android.graphics.Path
import android.graphics.RectF
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.drawscope.drawIntoCanvas
import androidx.compose.ui.graphics.nativeCanvas
import androidx.compose.ui.graphics.toArgb
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.ocd.screenprotector.core.ScreenGeometry
import java.util.Locale

private data class RulerBand(val px: Int, val color: Color)

private val rulerBands = listOf(
    RulerBand(1, Color(0xFF22FF88)),
    RulerBand(2, Color(0xFF38BDF8)),
    RulerBand(4, Color(0xFFFBBF24)),
    RulerBand(6, Color(0xFFFB923C)),
    RulerBand(8, Color(0xFFF87171))
)

@Composable
fun OcclusionRuler(
    geometry: ScreenGeometry,
    manualCornerRadiusPx: Float?,
    modifier: Modifier = Modifier
) {
    Box(modifier = modifier.fillMaxSize()) {
        Canvas(modifier = Modifier.fillMaxSize()) {
            drawRect(Color.Black)

            drawIntoCanvas { canvas ->
                val native = canvas.nativeCanvas
                for (band in rulerBands) {
                    val depthPx = if (band.px == 1) 0f else band.px.toFloat()
                    val inset = depthPx + 0.5f

                    val tl = ((manualCornerRadiusPx ?: geometry.topLeftRadiusPx) - inset).coerceAtLeast(0f)
                    val tr = ((manualCornerRadiusPx ?: geometry.topRightRadiusPx) - inset).coerceAtLeast(0f)
                    val br = ((manualCornerRadiusPx ?: geometry.bottomRightRadiusPx) - inset).coerceAtLeast(0f)
                    val bl = ((manualCornerRadiusPx ?: geometry.bottomLeftRadiusPx) - inset).coerceAtLeast(0f)

                    val paint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                        color = band.color.toArgb()
                        style = Paint.Style.STROKE
                        strokeWidth = 1f
                    }
                    val rect = RectF(inset, inset, size.width - inset, size.height - inset)
                    val radii = floatArrayOf(tl, tl, tr, tr, br, br, bl, bl)
                    val path = Path().apply {
                        addRoundRect(rect, radii, Path.Direction.CW)
                    }
                    native.drawPath(path, paint)
                }
            }
        }

        Column(
            modifier = Modifier
                .align(Alignment.Center)
                .padding(horizontal = 28.dp),
            horizontalAlignment = Alignment.CenterHorizontally,
            verticalArrangement = Arrangement.spacedBy(14.dp)
        ) {
            Column(horizontalAlignment = Alignment.CenterHorizontally) {
                Text(
                    text = "贴后挡屏验收标尺",
                    color = Color.White,
                    fontSize = 18.sp,
                    fontWeight = FontWeight.SemiBold
                )
                Spacer(modifier = Modifier.height(4.dp))
                Text(
                    text = "${geometry.widthPx} × ${geometry.heightPx} px  ·  ${geometry.ppi.toInt()} PPI",
                    color = Color.White.copy(alpha = 0.55f),
                    fontSize = 12.sp,
                    fontFamily = FontFamily.Monospace
                )
            }

            Column(
                modifier = Modifier
                    .fillMaxWidth()
                    .background(Color.White.copy(alpha = 0.07f), RoundedCornerShape(16.dp))
                    .border(0.8.dp, Color.White.copy(alpha = 0.12f), RoundedCornerShape(16.dp))
                    .padding(16.dp),
                verticalArrangement = Arrangement.spacedBy(10.dp)
            ) {
                for (band in rulerBands) {
                    val mm = geometry.millimeters(band.px.toFloat())
                    Row(
                        modifier = Modifier.fillMaxWidth(),
                        verticalAlignment = Alignment.CenterVertically
                    ) {
                        Box(
                            modifier = Modifier
                                .width(24.dp)
                                .height(3.dp)
                                .background(band.color, RoundedCornerShape(2.dp))
                        )
                        Spacer(modifier = Modifier.width(12.dp))
                        Text(
                            text = "${band.px} px",
                            color = Color.White,
                            fontSize = 14.sp,
                            fontWeight = FontWeight.SemiBold,
                            fontFamily = FontFamily.Monospace,
                            modifier = Modifier.width(46.dp)
                        )
                        Text(
                            text = String.format(Locale.US, "≈ %.2f mm", mm),
                            color = Color.White.copy(alpha = 0.8f),
                            fontSize = 14.sp,
                            fontFamily = FontFamily.Monospace
                        )
                        Spacer(modifier = Modifier.weight(1f))
                        if (band.px == 1) {
                            Text(
                                text = "可见 = 零挡屏",
                                color = band.color,
                                fontSize = 11.sp,
                                fontWeight = FontWeight.Medium
                            )
                        }
                    }
                }
            }

            Text(
                text = "观察四边最外圈 1px 绿线是否完整可见；若被黑边遮挡，\n可对照最外可见色线读出大致挡屏像素与毫米值。",
                color = Color.White.copy(alpha = 0.55f),
                fontSize = 12.sp,
                textAlign = TextAlign.Center,
                lineHeight = 18.sp
            )
        }
    }
}
