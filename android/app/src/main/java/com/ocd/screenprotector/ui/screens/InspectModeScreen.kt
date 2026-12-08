package com.ocd.screenprotector.ui.screens

import androidx.activity.compose.BackHandler
import androidx.compose.animation.AnimatedVisibility
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.ocd.screenprotector.core.PreferencesStore
import com.ocd.screenprotector.core.ScreenGeometry
import com.ocd.screenprotector.ui.components.OcclusionRuler

enum class InspectTab(val label: String) {
    RULER("挡屏标尺"),
    PURE_WHITE("照气泡"),
    SCREEN_TEST("查灰验屏")
}

enum class ScreenTestColor(val label: String, val color: Color) {
    BLACK("纯黑查灰", Color(0xFF000000)),
    RED("红", Color(0xFFFF0000)),
    GREEN("绿", Color(0xFF00FF00)),
    BLUE("蓝", Color(0xFF0000FF)),
    GRAY("灰阶", Color(0xFF808080))
}

@Composable
fun InspectModeScreen(
    prefs: PreferencesStore,
    geometry: ScreenGeometry,
    selectedTab: InspectTab,
    selectedTestColor: ScreenTestColor,
    onSelectTab: (InspectTab) -> Unit,
    onSelectTestColor: (ScreenTestColor) -> Unit,
    onClose: () -> Unit
) {
    BackHandler { onClose() }

    var showControls by remember { mutableStateOf(true) }
    val cornerOverride = if (prefs.manualCornerOverride) prefs.manualCornerRadiusPx else null
    val interactionSource = remember { MutableInteractionSource() }

    Box(
        modifier = Modifier
            .fillMaxSize()
            .clickable(
                interactionSource = interactionSource,
                indication = null
            ) {
                showControls = !showControls
            }
    ) {
        when (selectedTab) {
            InspectTab.RULER -> OcclusionRuler(
                geometry = geometry,
                manualCornerRadiusPx = cornerOverride
            )
            InspectTab.PURE_WHITE -> Box(
                modifier = Modifier
                    .fillMaxSize()
                    .background(Color.White)
            )
            InspectTab.SCREEN_TEST -> Box(
                modifier = Modifier
                    .fillMaxSize()
                    .background(selectedTestColor.color)
            )
        }

        AnimatedVisibility(
            visible = showControls,
            enter = fadeIn(),
            exit = fadeOut(),
            modifier = Modifier
                .align(Alignment.BottomCenter)
                .navigationBarsPadding()
                .padding(bottom = 24.dp)
        ) {
            Column(
                horizontalAlignment = Alignment.CenterHorizontally,
                verticalArrangement = Arrangement.spacedBy(10.dp)
            ) {
                if (selectedTab == InspectTab.SCREEN_TEST) {
                    Row(
                        modifier = Modifier
                            .background(Color.Black.copy(alpha = 0.72f), CircleShape)
                            .border(0.8.dp, Color.White.copy(alpha = 0.16f), CircleShape)
                            .padding(5.dp),
                        horizontalArrangement = Arrangement.spacedBy(6.dp),
                        verticalAlignment = Alignment.CenterVertically
                    ) {
                        for (item in ScreenTestColor.entries) {
                            val active = selectedTestColor == item
                            Row(
                                modifier = Modifier
                                    .clip(CircleShape)
                                    .background(if (active) Color.White else Color.Black.copy(alpha = 0.72f))
                                    .clickable { onSelectTestColor(item) }
                                    .padding(horizontal = 9.dp, vertical = 6.dp),
                                verticalAlignment = Alignment.CenterVertically,
                                horizontalArrangement = Arrangement.spacedBy(4.dp)
                            ) {
                                Box(
                                    modifier = Modifier
                                        .size(10.dp)
                                        .background(item.color, CircleShape)
                                        .border(0.6.dp, Color.White.copy(alpha = 0.45f), CircleShape)
                                )
                                Text(
                                    text = item.label,
                                    color = if (active) Color.Black else Color.White.copy(alpha = 0.88f),
                                    fontSize = 11.sp,
                                    fontWeight = FontWeight.SemiBold
                                )
                            }
                        }
                    }
                }

                Row(
                    modifier = Modifier
                        .background(Color.Black.copy(alpha = 0.80f), CircleShape)
                        .border(0.8.dp, Color.White.copy(alpha = 0.18f), CircleShape)
                        .padding(6.dp),
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.spacedBy(4.dp)
                ) {
                    for (tab in InspectTab.entries) {
                        val selected = selectedTab == tab
                        Text(
                            text = tab.label,
                            color = if (selected) Color.Black else Color.White.copy(alpha = 0.86f),
                            fontSize = 12.sp,
                            fontWeight = FontWeight.SemiBold,
                            modifier = Modifier
                                .clip(CircleShape)
                                .background(if (selected) Color.White else Color.Transparent)
                                .clickable { onSelectTab(tab) }
                                .padding(horizontal = 12.dp, vertical = 8.dp)
                        )
                    }

                    Text(
                        text = "✕",
                        color = Color.White.copy(alpha = 0.9f),
                        fontSize = 14.sp,
                        fontWeight = FontWeight.Bold,
                        modifier = Modifier
                            .clip(CircleShape)
                            .clickable { onClose() }
                            .padding(horizontal = 12.dp, vertical = 8.dp)
                    )
                }
            }
        }
    }
}
