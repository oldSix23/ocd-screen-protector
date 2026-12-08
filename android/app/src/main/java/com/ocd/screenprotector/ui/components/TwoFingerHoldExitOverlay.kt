package com.ocd.screenprotector.ui.components

import android.os.SystemClock
import android.view.HapticFeedbackConstants
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableFloatStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberUpdatedState
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.input.pointer.PointerId
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.platform.LocalView
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import kotlinx.coroutines.delay
import kotlin.math.hypot

/**
 * 全屏防误触吞噬层 + 精确「双指静止长按 1 秒」退出判定。
 * 单指点击、擦拭拖动、手掌按压全部静默消费；任一手指位移 > 12dp 即作废。
 */
@Composable
fun TwoFingerHoldExitOverlay(
    holdDurationMs: Long = 1000L,
    onExit: () -> Unit,
    modifier: Modifier = Modifier
) {
    val currentOnExit by rememberUpdatedState(onExit)
    val density = LocalDensity.current
    val maxMovePx = remember(density) { with(density) { 12.dp.toPx() } }
    val view = LocalView.current

    var holdingTwoFingers by remember { mutableStateOf(false) }
    var progress by remember { mutableFloatStateOf(0f) }

    LaunchedEffect(holdingTwoFingers) {
        if (!holdingTwoFingers) {
            progress = 0f
            return@LaunchedEffect
        }
        val startMs = SystemClock.elapsedRealtime()
        while (holdingTwoFingers) {
            val elapsed = SystemClock.elapsedRealtime() - startMs
            val fraction = (elapsed.toFloat() / holdDurationMs.toFloat()).coerceIn(0f, 1f)
            progress = fraction
            if (fraction >= 1f) {
                holdingTwoFingers = false
                progress = 0f
                view.performHapticFeedback(HapticFeedbackConstants.LONG_PRESS)
                currentOnExit()
                break
            }
            delay(16L)
        }
    }

    Box(
        modifier = modifier
            .fillMaxSize()
            .pointerInput(maxMovePx) {
                awaitPointerEventScope {
                    val origins = mutableMapOf<PointerId, Offset>()
                    var invalidatedUntilRelease = false

                    while (true) {
                        val event = awaitPointerEvent()
                        for (change in event.changes) {
                            // 吞掉一切屏幕触摸，彻底防误触
                            change.consume()
                            if (change.pressed) {
                                if (!origins.containsKey(change.id)) {
                                    origins[change.id] = change.position
                                } else {
                                    val origin = origins[change.id]!!
                                    val dist = hypot(
                                        (change.position.x - origin.x).toDouble(),
                                        (change.position.y - origin.y).toDouble()
                                    )
                                    if (dist > maxMovePx) {
                                        invalidatedUntilRelease = true
                                    }
                                }
                            } else {
                                origins.remove(change.id)
                            }
                        }

                        if (origins.isEmpty()) {
                            invalidatedUntilRelease = false
                        }

                        holdingTwoFingers = (origins.size == 2 && !invalidatedUntilRelease)
                    }
                }
            }
    ) {
        if (progress > 0.04f) {
            Column(
                modifier = Modifier
                    .align(Alignment.Center)
                    .background(Color.Black.copy(alpha = 0.78f), RoundedCornerShape(20.dp))
                    .border(0.8.dp, Color.White.copy(alpha = 0.16f), RoundedCornerShape(20.dp))
                    .padding(horizontal = 22.dp, vertical = 18.dp),
                horizontalAlignment = Alignment.CenterHorizontally,
                verticalArrangement = Arrangement.spacedBy(12.dp)
            ) {
                Box(
                    modifier = Modifier.size(66.dp),
                    contentAlignment = Alignment.Center
                ) {
                    Canvas(modifier = Modifier.size(66.dp)) {
                        drawCircle(
                            color = Color.White.copy(alpha = 0.18f),
                            style = Stroke(width = 3.dp.toPx())
                        )
                        drawArc(
                            color = Color(0xFF22FF88),
                            startAngle = -90f,
                            sweepAngle = 360f * progress,
                            useCenter = false,
                            style = Stroke(width = 3.5.dp.toPx(), cap = StrokeCap.Round)
                        )
                    }
                    Text(
                        text = "${(progress * 100).toInt()}%",
                        color = Color.White,
                        fontSize = 13.sp,
                        fontWeight = FontWeight.SemiBold
                    )
                }

                Text(
                    text = "继续按住退出贴膜模式",
                    color = Color.White.copy(alpha = 0.86f),
                    fontSize = 13.sp,
                    fontWeight = FontWeight.Medium
                )
            }
        }
    }
}
