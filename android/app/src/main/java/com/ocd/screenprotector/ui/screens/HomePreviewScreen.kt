package com.ocd.screenprotector.ui.screens

import android.view.HapticFeedbackConstants
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Switch
import androidx.compose.material3.SwitchDefaults
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.DisposableEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableDoubleStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalView
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.ocd.screenprotector.core.LevelSensorMonitor
import com.ocd.screenprotector.core.OutlineColorOption
import com.ocd.screenprotector.core.PreferencesStore
import com.ocd.screenprotector.core.ScreenGeometry
import com.ocd.screenprotector.ui.components.LevelOverlay
import com.ocd.screenprotector.ui.components.OutlineCanvas

@Composable
fun HomePreviewScreen(
    prefs: PreferencesStore,
    geometry: ScreenGeometry,
    onStartApplying: () -> Unit,
    onOpenInspect: () -> Unit
) {
    val context = LocalContext.current
    val view = LocalView.current

    var showAdvancedSheet by remember { mutableStateOf(false) }
    var rollDeg by remember { mutableDoubleStateOf(0.0) }
    var pitchDeg by remember { mutableDoubleStateOf(0.0) }
    var isLevel by remember { mutableStateOf(false) }

    DisposableEffect(prefs.showLevelOverlay) {
        val monitor = if (prefs.showLevelOverlay && prefs.capabilities.supportsLevelOverlay) {
            LevelSensorMonitor(context) { r, p, lvl ->
                rollDeg = r
                pitchDeg = p
                isLevel = lvl
            }.also { it.start() }
        } else {
            null
        }
        onDispose { monitor?.stop() }
    }

    val cornerOverride = if (prefs.manualCornerOverride) prefs.manualCornerRadiusPx else null

    Box(modifier = Modifier.fillMaxSize()) {
        // 1. 100% 真实全屏对位轮廓实时预览
        OutlineCanvas(
            geometry = geometry,
            lineColor = prefs.outlineColor.color,
            lineWidthPx = prefs.lineWidthPx,
            insetOffsetPx = prefs.insetOffsetPx,
            manualCornerRadiusPx = cornerOverride,
            showOutline = true,
            showCenterAxis = prefs.showCenterAxis
        )

        // 2. 开启水平仪时背景同步预览
        if (prefs.showLevelOverlay && prefs.capabilities.supportsLevelOverlay) {
            LevelOverlay(
                rollDeg = rollDeg,
                pitchDeg = pitchDeg,
                isLevel = isLevel,
                alpha = 0.45f,
                modifier = Modifier.align(Alignment.Center)
            )
        }

        // 3. 中央极简半透明控制卡
        Column(
            modifier = Modifier
                .align(Alignment.Center)
                .padding(horizontal = 26.dp)
                .fillMaxWidth()
                .background(Color(0xE014161B), RoundedCornerShape(24.dp))
                .border(0.8.dp, Color.White.copy(alpha = 0.14f), RoundedCornerShape(24.dp))
                .padding(22.dp),
            horizontalAlignment = Alignment.CenterHorizontally,
            verticalArrangement = Arrangement.spacedBy(18.dp)
        ) {
            Column(horizontalAlignment = Alignment.CenterHorizontally) {
                Text(
                    text = "强迫症贴膜",
                    color = Color.White,
                    fontSize = 22.sp,
                    fontWeight = FontWeight.Bold
                )
                Spacer(modifier = Modifier.height(4.dp))
                Text(
                    text = "AA 区物理像素对位 · 屏内防误触",
                    color = Color.White.copy(alpha = 0.58f),
                    fontSize = 12.sp
                )
            }

            Column(
                modifier = Modifier.fillMaxWidth(),
                verticalArrangement = Arrangement.spacedBy(14.dp)
            ) {
                // 线色
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Text(
                        text = "线条颜色",
                        color = Color.White.copy(alpha = 0.88f),
                        fontSize = 14.sp,
                        fontWeight = FontWeight.Medium
                    )
                    Spacer(modifier = Modifier.weight(1f))
                    Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                        for (option in OutlineColorOption.entries) {
                            val selected = prefs.outlineColor == option
                            Row(
                                modifier = Modifier
                                    .clip(CircleShape)
                                    .background(if (selected) Color.White else Color.White.copy(alpha = 0.10f))
                                    .clickable { prefs.updateOutlineColor(option) }
                                    .padding(horizontal = 10.dp, vertical = 6.dp),
                                verticalAlignment = Alignment.CenterVertically,
                                horizontalArrangement = Arrangement.spacedBy(5.dp)
                            ) {
                                Box(
                                    modifier = Modifier
                                        .size(10.dp)
                                        .background(option.color, CircleShape)
                                        .border(0.5.dp, Color.Black.copy(alpha = 0.25f), CircleShape)
                                )
                                Text(
                                    text = option.label,
                                    color = if (selected) Color.Black else Color.White.copy(alpha = 0.82f),
                                    fontSize = 12.sp,
                                    fontWeight = FontWeight.Medium
                                )
                            }
                        }
                    }
                }

                // 线宽
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Text(
                        text = "线条粗细",
                        color = Color.White.copy(alpha = 0.88f),
                        fontSize = 14.sp,
                        fontWeight = FontWeight.Medium
                    )
                    Spacer(modifier = Modifier.weight(1f))
                    Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                        for (px in listOf(1, 2, 3)) {
                            val selected = prefs.lineWidthPx == px
                            Box(
                                modifier = Modifier
                                    .width(46.dp)
                                    .height(28.dp)
                                    .clip(CircleShape)
                                    .background(if (selected) Color.White else Color.White.copy(alpha = 0.10f))
                                    .clickable { prefs.updateLineWidthPx(px) },
                                contentAlignment = Alignment.Center
                            ) {
                                Text(
                                    text = "${px}px",
                                    color = if (selected) Color.Black else Color.White.copy(alpha = 0.82f),
                                    fontSize = 12.sp,
                                    fontWeight = FontWeight.SemiBold,
                                    fontFamily = FontFamily.Monospace
                                )
                            }
                        }
                    }
                }

                // 仅在硬件支持传感器时展示水平仪开关
                if (prefs.capabilities.supportsLevelOverlay) {
                    Row(
                        modifier = Modifier.fillMaxWidth(),
                        verticalAlignment = Alignment.CenterVertically
                    ) {
                        Column(modifier = Modifier.weight(1f)) {
                            Text(
                                text = "十字水平仪",
                                color = Color.White.copy(alpha = 0.88f),
                                fontSize = 14.sp,
                                fontWeight = FontWeight.Medium
                            )
                            Text(
                                text = "辅助手机桌面放平，贴 UV 膜更稳",
                                color = Color.White.copy(alpha = 0.45f),
                                fontSize = 11.sp
                            )
                        }
                        Switch(
                            checked = prefs.showLevelOverlay,
                            onCheckedChange = { prefs.updateShowLevelOverlay(it) },
                            colors = SwitchDefaults.colors(
                                checkedThumbColor = Color.Black,
                                checkedTrackColor = Color(0xFF22FF88)
                            )
                        )
                    }
                }
            }

            // 主按钮
            Column(
                modifier = Modifier.fillMaxWidth(),
                horizontalAlignment = Alignment.CenterHorizontally,
                verticalArrangement = Arrangement.spacedBy(8.dp)
            ) {
                Box(
                    modifier = Modifier
                        .fillMaxWidth()
                        .height(50.dp)
                        .clip(RoundedCornerShape(14.dp))
                        .background(Color(0xFF22FF88))
                        .clickable {
                            view.performHapticFeedback(HapticFeedbackConstants.KEYBOARD_TAP)
                            onStartApplying()
                        },
                    contentAlignment = Alignment.Center
                ) {
                    Text(
                        text = "进入贴膜模式",
                        color = Color.Black,
                        fontSize = 16.sp,
                        fontWeight = FontWeight.Bold
                    )
                }

                Text(
                    text = "${prefs.triggerMode.shortHint} · 双指长按退出",
                    color = Color.White.copy(alpha = 0.50f),
                    fontSize = 11.sp,
                    textAlign = TextAlign.Center
                )
            }

            HorizontalDivider(color = Color.White.copy(alpha = 0.12f))

            // 底部轻量二级入口
            Row(
                modifier = Modifier.fillMaxWidth(),
                verticalAlignment = Alignment.CenterVertically
            ) {
                Text(
                    text = "贴后验收",
                    color = Color.White.copy(alpha = 0.88f),
                    fontSize = 13.sp,
                    fontWeight = FontWeight.Medium,
                    modifier = Modifier
                        .clip(RoundedCornerShape(8.dp))
                        .clickable { onOpenInspect() }
                        .padding(horizontal = 6.dp, vertical = 4.dp)
                )
                Spacer(modifier = Modifier.weight(1f))
                Text(
                    text = "更多设置",
                    color = Color.White.copy(alpha = 0.70f),
                    fontSize = 13.sp,
                    fontWeight = FontWeight.Medium,
                    modifier = Modifier
                        .clip(RoundedCornerShape(8.dp))
                        .clickable { showAdvancedSheet = true }
                        .padding(horizontal = 6.dp, vertical = 4.dp)
                )
            }
        }
    }

    if (showAdvancedSheet) {
        AdvancedSettingsSheet(
            prefs = prefs,
            geometry = geometry,
            onDismiss = { showAdvancedSheet = false }
        )
    }
}
