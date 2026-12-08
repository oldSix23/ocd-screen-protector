package com.ocd.screenprotector.ui.screens

import android.view.HapticFeedbackConstants
import androidx.activity.compose.BackHandler
import androidx.compose.animation.AnimatedVisibility
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.DisposableEffect
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableDoubleStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalView
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.ocd.screenprotector.core.DeskTapMonitor
import com.ocd.screenprotector.core.LevelSensorMonitor
import com.ocd.screenprotector.core.PreferencesStore
import com.ocd.screenprotector.core.ScreenGeometry
import com.ocd.screenprotector.core.TriggerMode
import com.ocd.screenprotector.ui.components.LevelOverlay
import com.ocd.screenprotector.ui.components.OutlineCanvas
import com.ocd.screenprotector.ui.components.TwoFingerHoldExitOverlay
import kotlinx.coroutines.delay

@Composable
fun ApplyingModeScreen(
    prefs: PreferencesStore,
    geometry: ScreenGeometry,
    showOutline: Boolean,
    onToggleOutline: () -> Unit,
    onExit: () -> Unit
) {
    val context = LocalContext.current
    val view = LocalView.current

    // 贴膜模式下拦截系统返回键/边缘返回手势，防止擦屏误退
    BackHandler(enabled = true) { }

    var showEntryToast by remember { mutableStateOf(true) }
    var rollDeg by remember { mutableDoubleStateOf(0.0) }
    var pitchDeg by remember { mutableDoubleStateOf(0.0) }
    var isLevel by remember { mutableStateOf(false) }

    LaunchedEffect(Unit) {
        delay(2200L)
        showEntryToast = false
    }

    DisposableEffect(prefs.showLevelOverlay) {
        val levelMonitor = if (prefs.showLevelOverlay && prefs.capabilities.supportsLevelOverlay) {
            LevelSensorMonitor(context) { r, p, lvl ->
                if (lvl && !isLevel) {
                    view.performHapticFeedback(HapticFeedbackConstants.CLOCK_TICK)
                }
                rollDeg = r
                pitchDeg = p
                isLevel = lvl
            }.also { it.start() }
        } else {
            null
        }
        onDispose { levelMonitor?.stop() }
    }

    DisposableEffect(prefs.triggerMode) {
        val tapMonitor = if (prefs.triggerMode == TriggerMode.DESK_TAP && prefs.capabilities.supportsAccelerometer) {
            DeskTapMonitor(context) {
                view.performHapticFeedback(HapticFeedbackConstants.CLOCK_TICK)
                onToggleOutline()
            }.also { it.start() }
        } else {
            null
        }
        onDispose { tapMonitor?.stop() }
    }

    val cornerOverride = if (prefs.manualCornerOverride) prefs.manualCornerRadiusPx else null
    val exitHint = if (prefs.triggerMode == TriggerMode.VOLUME_KEY) {
        "双指静止长按 1 秒退出 · 或连按 3 次音量键"
    } else {
        "双指静止长按 1 秒退出"
    }

    Box(modifier = Modifier.fillMaxSize()) {
        // 1. 纯黑 / 对位轮廓画布
        OutlineCanvas(
            geometry = geometry,
            lineColor = prefs.outlineColor.color,
            lineWidthPx = prefs.lineWidthPx,
            insetOffsetPx = prefs.insetOffsetPx,
            manualCornerRadiusPx = cornerOverride,
            showOutline = showOutline,
            showCenterAxis = prefs.showCenterAxis
        )

        // 2. 十字水平仪（切纯黑查灰时自动隐去）
        if (showOutline && prefs.showLevelOverlay && prefs.capabilities.supportsLevelOverlay) {
            LevelOverlay(
                rollDeg = rollDeg,
                pitchDeg = pitchDeg,
                isLevel = isLevel,
                modifier = Modifier.align(Alignment.Center)
            )
        }

        // 3. 首次进入 2.2 秒极简提示
        AnimatedVisibility(
            visible = showEntryToast,
            enter = fadeIn(),
            exit = fadeOut(),
            modifier = Modifier.align(Alignment.Center)
        ) {
            Column(
                modifier = Modifier
                    .background(Color.Black.copy(alpha = 0.78f), RoundedCornerShape(16.dp))
                    .border(0.8.dp, Color.White.copy(alpha = 0.14f), RoundedCornerShape(16.dp))
                    .padding(horizontal = 18.dp, vertical = 12.dp),
                horizontalAlignment = Alignment.CenterHorizontally,
                verticalArrangement = Arrangement.spacedBy(5.dp)
            ) {
                Text(
                    text = prefs.triggerMode.shortHint,
                    color = Color.White.copy(alpha = 0.92f),
                    fontSize = 13.sp,
                    fontWeight = FontWeight.SemiBold,
                    textAlign = TextAlign.Center
                )
                Text(
                    text = exitHint,
                    color = Color.White.copy(alpha = 0.62f),
                    fontSize = 12.sp,
                    textAlign = TextAlign.Center
                )
            }
        }

        // 4. 全屏吞触摸防误触 + 双指静止长按 1 秒退出
        TwoFingerHoldExitOverlay(
            holdDurationMs = 1000L,
            onExit = onExit
        )
    }
}
