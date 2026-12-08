package com.ocd.screenprotector

import android.os.Build
import android.os.Bundle
import android.os.SystemClock
import android.view.HapticFeedbackConstants
import android.view.KeyEvent
import android.view.WindowManager
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.darkColorScheme
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.core.view.WindowCompat
import androidx.core.view.WindowInsetsCompat
import androidx.core.view.WindowInsetsControllerCompat
import com.ocd.screenprotector.core.PreferencesStore
import com.ocd.screenprotector.core.ScreenGeometry
import com.ocd.screenprotector.core.TriggerMode
import com.ocd.screenprotector.ui.screens.ApplyingModeScreen
import com.ocd.screenprotector.ui.screens.HomePreviewScreen
import com.ocd.screenprotector.ui.screens.InspectModeScreen
import com.ocd.screenprotector.ui.screens.InspectTab
import com.ocd.screenprotector.ui.screens.ScreenTestColor

private enum class AppScreen {
    HOME,
    APPLYING,
    INSPECT
}

class MainActivity : ComponentActivity() {
    private lateinit var prefs: PreferencesStore
    private var currentScreen by mutableStateOf(AppScreen.HOME)
    private var showOutlineInApplying by mutableStateOf(true)
    private var inspectTab by mutableStateOf(InspectTab.RULER)
    private var inspectTestColor by mutableStateOf(ScreenTestColor.BLACK)
    private var geometry by mutableStateOf<ScreenGeometry?>(null)

    private val recentVolumePressTimestamps = mutableListOf<Long>()
    private var isLockTaskActive = false

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        enableEdgeToEdge()
        configureCutoutDisplay()

        prefs = PreferencesStore(applicationContext)
        geometry = ScreenGeometry.capture(this, window.decorView.rootWindowInsets)

        window.decorView.setOnApplyWindowInsetsListener { view, insets ->
            val captured = ScreenGeometry.capture(this, insets)
            // 仅在首次或几何数据更完整时更新，避免隐藏系统栏后丢失圆角/挖孔数据
            val existing = geometry
            if (existing == null || (!existing.hasHardwareCornerRadius && captured.hasHardwareCornerRadius) || (existing.cutoutPath == null && captured.cutoutPath != null)) {
                geometry = captured
            }
            view.onApplyWindowInsets(insets)
        }

        setContent {
            val activeGeometry = geometry ?: ScreenGeometry.capture(this, null)

            LaunchedEffect(currentScreen, inspectTab, inspectTestColor, prefs.autoMaxBrightness) {
                applyWindowSessionState()
            }

            MaterialTheme(colorScheme = darkColorScheme()) {
                Box(
                    modifier = Modifier
                        .fillMaxSize()
                        .background(Color.Black)
                ) {
                    when (currentScreen) {
                        AppScreen.HOME -> HomePreviewScreen(
                            prefs = prefs,
                            geometry = activeGeometry,
                            onStartApplying = { enterApplyingMode() },
                            onOpenInspect = {
                                inspectTab = InspectTab.RULER
                                currentScreen = AppScreen.INSPECT
                            }
                        )

                        AppScreen.APPLYING -> ApplyingModeScreen(
                            prefs = prefs,
                            geometry = activeGeometry,
                            showOutline = showOutlineInApplying,
                            onToggleOutline = { showOutlineInApplying = !showOutlineInApplying },
                            onExit = { exitApplyingMode() }
                        )

                        AppScreen.INSPECT -> InspectModeScreen(
                            prefs = prefs,
                            geometry = activeGeometry,
                            selectedTab = inspectTab,
                            selectedTestColor = inspectTestColor,
                            onSelectTab = { inspectTab = it },
                            onSelectTestColor = { inspectTestColor = it },
                            onClose = {
                                currentScreen = AppScreen.HOME
                            }
                        )
                    }
                }
            }
        }
    }

    override fun onPause() {
        super.onPause()
        // 离开前台立即恢复亮度，绝不残留高亮
        restoreBrightnessAndWakeLock()
    }

    override fun onResume() {
        super.onResume()
        applyWindowSessionState()
    }

    /**
     * Android 原生音量键拦截：
     * 贴膜模式下直接吞掉音量键事件（不改系统音量、不弹音量条），
     * 短按秒切「对位轮廓 / 100% 纯黑查灰」，1.2 秒内连按 3 次直接退出。
     */
    override fun onKeyDown(keyCode: Int, event: KeyEvent?): Boolean {
        if (currentScreen == AppScreen.APPLYING &&
            prefs.triggerMode == TriggerMode.VOLUME_KEY &&
            (keyCode == KeyEvent.KEYCODE_VOLUME_UP || keyCode == KeyEvent.KEYCODE_VOLUME_DOWN)
        ) {
            if (event?.repeatCount == 0) {
                handleVolumeShortPress()
            }
            return true
        }
        return super.onKeyDown(keyCode, event)
    }

    override fun onKeyUp(keyCode: Int, event: KeyEvent?): Boolean {
        if (currentScreen == AppScreen.APPLYING &&
            prefs.triggerMode == TriggerMode.VOLUME_KEY &&
            (keyCode == KeyEvent.KEYCODE_VOLUME_UP || keyCode == KeyEvent.KEYCODE_VOLUME_DOWN)
        ) {
            return true
        }
        return super.onKeyUp(keyCode, event)
    }

    private fun handleVolumeShortPress() {
        val now = SystemClock.elapsedRealtime()
        recentVolumePressTimestamps.removeAll { now - it > 1200L }
        recentVolumePressTimestamps.add(now)

        window.decorView.performHapticFeedback(HapticFeedbackConstants.CLOCK_TICK)

        if (recentVolumePressTimestamps.size >= 3) {
            recentVolumePressTimestamps.clear()
            exitApplyingMode()
        } else {
            showOutlineInApplying = !showOutlineInApplying
        }
    }

    private fun enterApplyingMode() {
        recentVolumePressTimestamps.clear()
        showOutlineInApplying = true
        currentScreen = AppScreen.APPLYING

        if (prefs.enableScreenPinning) {
            window.decorView.postDelayed({
                if (currentScreen == AppScreen.APPLYING) {
                    try {
                        startLockTask()
                        isLockTaskActive = true
                    } catch (_: Exception) {
                        isLockTaskActive = false
                    }
                }
            }, 120L)
        }
    }

    private fun exitApplyingMode() {
        recentVolumePressTimestamps.clear()
        if (isLockTaskActive) {
            try {
                stopLockTask()
            } catch (_: Exception) {
            } finally {
                isLockTaskActive = false
            }
        }
        currentScreen = AppScreen.HOME
    }

    private fun configureCutoutDisplay() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            window.attributes = window.attributes.apply {
                layoutInDisplayCutoutMode =
                    WindowManager.LayoutParams.LAYOUT_IN_DISPLAY_CUTOUT_MODE_ALWAYS
            }
        } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            window.attributes = window.attributes.apply {
                layoutInDisplayCutoutMode =
                    WindowManager.LayoutParams.LAYOUT_IN_DISPLAY_CUTOUT_MODE_SHORT_EDGES
            }
        }
    }

    private fun applyWindowSessionState() {
        val controller = WindowCompat.getInsetsController(window, window.decorView)
        controller.systemBarsBehavior =
            WindowInsetsControllerCompat.BEHAVIOR_SHOW_TRANSIENT_BARS_BY_SWIPE

        when (currentScreen) {
            AppScreen.HOME -> {
                controller.show(WindowInsetsCompat.Type.systemBars())
                restoreBrightnessAndWakeLock()
            }

            AppScreen.APPLYING -> {
                controller.hide(WindowInsetsCompat.Type.systemBars())
                window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                setWindowBrightness(if (prefs.autoMaxBrightness) 0.92f else WindowManager.LayoutParams.BRIGHTNESS_OVERRIDE_NONE)
            }

            AppScreen.INSPECT -> {
                controller.hide(WindowInsetsCompat.Type.systemBars())
                window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                val target = when {
                    inspectTab == InspectTab.PURE_WHITE -> 1.0f
                    inspectTab == InspectTab.SCREEN_TEST && inspectTestColor == ScreenTestColor.BLACK ->
                        WindowManager.LayoutParams.BRIGHTNESS_OVERRIDE_NONE
                    inspectTab == InspectTab.SCREEN_TEST -> 0.95f
                    prefs.autoMaxBrightness -> 0.92f
                    else -> WindowManager.LayoutParams.BRIGHTNESS_OVERRIDE_NONE
                }
                setWindowBrightness(target)
            }
        }
    }

    private fun restoreBrightnessAndWakeLock() {
        window.clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
        setWindowBrightness(WindowManager.LayoutParams.BRIGHTNESS_OVERRIDE_NONE)
    }

    private fun setWindowBrightness(brightness: Float) {
        val params = window.attributes
        if (params.screenBrightness != brightness) {
            params.screenBrightness = brightness
            window.attributes = params
        }
    }
}
