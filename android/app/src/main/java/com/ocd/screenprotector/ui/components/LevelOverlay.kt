package com.ocd.screenprotector.ui.components

import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import java.util.Locale
import kotlin.math.hypot

@Composable
fun LevelOverlay(
    rollDeg: Double,
    pitchDeg: Double,
    isLevel: Boolean,
    alpha: Float = 1f,
    modifier: Modifier = Modifier
) {
    val accent = if (isLevel) {
        Color(0xFF22FF88).copy(alpha = alpha)
    } else {
        Color.White.copy(alpha = 0.65f * alpha)
    }
    val tilt = hypot(rollDeg, pitchDeg)

    Column(
        modifier = modifier,
        horizontalAlignment = Alignment.CenterHorizontally,
        verticalArrangement = Arrangement.spacedBy(12.dp)
    ) {
        Box(
            modifier = Modifier.size(140.dp),
            contentAlignment = Alignment.Center
        ) {
            Canvas(modifier = Modifier.size(140.dp)) {
                val center = Offset(size.width / 2f, size.height / 2f)
                val ringRadius = 56.dp.toPx()
                val maxBubbleOffset = 40.dp.toPx()

                // 外环与中心目标小环
                drawCircle(
                    color = accent.copy(alpha = accent.alpha * 0.45f),
                    radius = ringRadius,
                    center = center,
                    style = Stroke(width = 1.dp.toPx())
                )
                drawCircle(
                    color = accent.copy(alpha = accent.alpha * 0.85f),
                    radius = 9.dp.toPx(),
                    center = center,
                    style = Stroke(width = 1.2.dp.toPx())
                )

                // 固定十字准星
                val lineHalf = ringRadius + 12.dp.toPx()
                drawLine(
                    color = accent.copy(alpha = accent.alpha * 0.35f),
                    start = Offset(center.x - lineHalf, center.y),
                    end = Offset(center.x + lineHalf, center.y),
                    strokeWidth = 1.dp.toPx()
                )
                drawLine(
                    color = accent.copy(alpha = accent.alpha * 0.35f),
                    start = Offset(center.x, center.y - lineHalf),
                    end = Offset(center.x, center.y + lineHalf),
                    strokeWidth = 1.dp.toPx()
                )

                // 实时气泡
                val dx = (rollDeg / 15.0).coerceIn(-1.0, 1.0).toFloat() * maxBubbleOffset
                val dy = (-pitchDeg / 15.0).coerceIn(-1.0, 1.0).toFloat() * maxBubbleOffset
                drawCircle(
                    color = accent,
                    radius = 6.dp.toPx(),
                    center = Offset(center.x + dx, center.y + dy)
                )
            }
        }

        Text(
            text = if (isLevel) "已水平 · 0.0°" else String.format(Locale.US, "%.1f°", tilt),
            color = accent,
            fontSize = 12.sp,
            fontWeight = FontWeight.Medium,
            fontFamily = FontFamily.Monospace,
            modifier = Modifier
                .background(Color.Black.copy(alpha = 0.55f * alpha), shape = CircleShape)
                .padding(horizontal = 10.dp, vertical = 4.dp)
        )
    }
}
