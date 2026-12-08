package com.ocd.screenprotector.ui.screens

import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.ModalBottomSheet
import androidx.compose.material3.RadioButton
import androidx.compose.material3.RadioButtonDefaults
import androidx.compose.material3.Slider
import androidx.compose.material3.SliderDefaults
import androidx.compose.material3.Switch
import androidx.compose.material3.SwitchDefaults
import androidx.compose.material3.Text
import androidx.compose.material3.rememberModalBottomSheetState
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.ocd.screenprotector.core.PreferencesStore
import com.ocd.screenprotector.core.ScreenGeometry
import kotlin.math.roundToInt

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun AdvancedSettingsSheet(
    prefs: PreferencesStore,
    geometry: ScreenGeometry,
    onDismiss: () -> Unit
) {
    val sheetState = rememberModalBottomSheetState(skipPartiallyExpanded = true)

    ModalBottomSheet(
        onDismissRequest = onDismiss,
        sheetState = sheetState,
        containerColor = Color(0xFF14161B),
        contentColor = Color.White
    ) {
        Column(
            modifier = Modifier
                .fillMaxWidth()
                .verticalScroll(rememberScrollState())
                .padding(horizontal = 20.dp)
                .padding(bottom = 32.dp),
            verticalArrangement = Arrangement.spacedBy(16.dp)
        ) {
            Text(
                text = "更多设置",
                fontSize = 18.sp,
                fontWeight = FontWeight.Bold,
                color = Color.White
            )

            // 1. 辅助线、亮度与强力防误触
            SectionCard(title = "辅助线与防误触") {
                SettingToggleRow(
                    title = "贴膜时自动拉高亮度",
                    subtitle = "防窥膜下更清晰，退出或切后台自动还原",
                    checked = prefs.autoMaxBrightness,
                    onCheckedChange = { prefs.updateAutoMaxBrightness(it) }
                )

                HorizontalDivider(color = Color.White.copy(alpha = 0.08f))

                SettingToggleRow(
                    title = "中心对齐十字虚线",
                    subtitle = "适合无黑边全透明膜、水凝软膜居中对齐",
                    checked = prefs.showCenterAxis,
                    onCheckedChange = { prefs.updateShowCenterAxis(it) }
                )

                HorizontalDivider(color = Color.White.copy(alpha = 0.08f))

                SettingToggleRow(
                    title = "强力锁屏（系统屏幕固定）",
                    subtitle = "调用系统屏幕固定彻底封死边缘返回；退出时自动解固定（部分定制 ROM 需弹窗确认）",
                    checked = prefs.enableScreenPinning,
                    onCheckedChange = { prefs.updateEnableScreenPinning(it) }
                )
            }

            // 2. 免触控切换方式（严格按能力裁剪）
            if (prefs.capabilities.availableTriggerModes.size > 1) {
                SectionCard(title = "免碰屏幕显隐线条（纯黑查灰）") {
                    for (mode in prefs.capabilities.availableTriggerModes) {
                        Row(
                            modifier = Modifier
                                .fillMaxWidth()
                                .clip(RoundedCornerShape(10.dp))
                                .clickable { prefs.updateTriggerMode(mode) }
                                .padding(vertical = 4.dp),
                            verticalAlignment = Alignment.CenterVertically
                        ) {
                            RadioButton(
                                selected = prefs.triggerMode == mode,
                                onClick = { prefs.updateTriggerMode(mode) },
                                colors = RadioButtonDefaults.colors(selectedColor = Color(0xFF22FF88))
                            )
                            Text(
                                text = mode.title,
                                color = Color.White.copy(alpha = 0.9f),
                                fontSize = 14.sp
                            )
                        }
                    }
                    Text(
                        text = "Android 端拦截音量键不会改变系统音量、也不弹系统音量条；1.2 秒内连按 3 次音量键可直接退出。",
                        color = Color.White.copy(alpha = 0.5f),
                        fontSize = 11.sp,
                        lineHeight = 16.sp
                    )
                }
            }

            // 3. 极客屏幕微调
            SectionCard(title = "极客屏幕微调（一般无需修改）") {
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Text(
                        text = "轮廓整体微内缩（微曲屏折射补偿）",
                        color = Color.White.copy(alpha = 0.88f),
                        fontSize = 13.sp,
                        modifier = Modifier.weight(1f)
                    )
                    Text(
                        text = "${prefs.insetOffsetPx} px",
                        color = Color(0xFF22FF88),
                        fontSize = 13.sp,
                        fontFamily = FontFamily.Monospace
                    )
                }
                Slider(
                    value = prefs.insetOffsetPx.toFloat(),
                    onValueChange = { prefs.updateInsetOffsetPx(it.roundToInt()) },
                    valueRange = 0f..6f,
                    steps = 5,
                    colors = SliderDefaults.colors(
                        thumbColor = Color(0xFF22FF88),
                        activeTrackColor = Color(0xFF22FF88)
                    )
                )

                HorizontalDivider(color = Color.White.copy(alpha = 0.08f))

                SettingToggleRow(
                    title = "手动覆盖 R 角曲率",
                    subtitle = if (geometry.hasHardwareCornerRadius) {
                        "系统已直读圆角（约 ${geometry.averageCornerRadiusPx.toInt()} px）"
                    } else {
                        "当前系统未上报圆角，可手动微调贴合 R 角"
                    },
                    checked = prefs.manualCornerOverride,
                    onCheckedChange = { enabled ->
                        if (enabled && prefs.manualCornerRadiusPx <= 0f) {
                            prefs.updateManualCornerRadiusPx(geometry.averageCornerRadiusPx)
                        }
                        prefs.updateManualCornerOverride(enabled)
                    }
                )

                if (prefs.manualCornerOverride) {
                    Row(
                        modifier = Modifier.fillMaxWidth(),
                        verticalAlignment = Alignment.CenterVertically
                    ) {
                        Text(
                            text = "圆角半径",
                            color = Color.White.copy(alpha = 0.75f),
                            fontSize = 12.sp,
                            modifier = Modifier.weight(1f)
                        )
                        Text(
                            text = "${prefs.manualCornerRadiusPx.toInt()} px",
                            color = Color(0xFF22FF88),
                            fontSize = 12.sp,
                            fontFamily = FontFamily.Monospace
                        )
                    }
                    Slider(
                        value = prefs.manualCornerRadiusPx,
                        onValueChange = { prefs.updateManualCornerRadiusPx(it) },
                        valueRange = 0f..220f,
                        colors = SliderDefaults.colors(
                            thumbColor = Color(0xFF22FF88),
                            activeTrackColor = Color(0xFF22FF88)
                        )
                    )
                }

                Spacer(modifier = Modifier.height(4.dp))
                Text(
                    text = "恢复自动校准参数",
                    color = Color(0xFFF87171),
                    fontSize = 13.sp,
                    fontWeight = FontWeight.Medium,
                    modifier = Modifier
                        .clip(RoundedCornerShape(8.dp))
                        .clickable { prefs.resetAdvancedCalibration(geometry.averageCornerRadiusPx) }
                        .padding(vertical = 6.dp)
                )
            }

            Text(
                text = "${geometry.deviceModel} · ${geometry.widthPx}×${geometry.heightPx} px · ${geometry.ppi.toInt()} PPI · v1.1.0",
                color = Color.White.copy(alpha = 0.42f),
                fontSize = 11.sp,
                fontFamily = FontFamily.Monospace
            )
        }
    }
}

@Composable
private fun SectionCard(
    title: String,
    content: @Composable () -> Unit
) {
    Column(
        modifier = Modifier.fillMaxWidth(),
        verticalArrangement = Arrangement.spacedBy(8.dp)
    ) {
        Text(
            text = title,
            color = Color.White.copy(alpha = 0.55f),
            fontSize = 12.sp,
            fontWeight = FontWeight.Medium
        )
        Column(
            modifier = Modifier
                .fillMaxWidth()
                .background(Color.White.copy(alpha = 0.06f), RoundedCornerShape(16.dp))
                .padding(14.dp),
            verticalArrangement = Arrangement.spacedBy(10.dp)
        ) {
            content()
        }
    }
}

@Composable
private fun SettingToggleRow(
    title: String,
    subtitle: String,
    checked: Boolean,
    onCheckedChange: (Boolean) -> Unit
) {
    Row(
        modifier = Modifier.fillMaxWidth(),
        verticalAlignment = Alignment.CenterVertically
    ) {
        Column(modifier = Modifier.weight(1f).padding(end = 12.dp)) {
            Text(
                text = title,
                color = Color.White.copy(alpha = 0.90f),
                fontSize = 14.sp,
                fontWeight = FontWeight.Medium
            )
            Text(
                text = subtitle,
                color = Color.White.copy(alpha = 0.48f),
                fontSize = 11.sp,
                lineHeight = 15.sp
            )
        }
        Switch(
            checked = checked,
            onCheckedChange = onCheckedChange,
            colors = SwitchDefaults.colors(
                checkedThumbColor = Color.Black,
                checkedTrackColor = Color(0xFF22FF88)
            )
        )
    }
}
