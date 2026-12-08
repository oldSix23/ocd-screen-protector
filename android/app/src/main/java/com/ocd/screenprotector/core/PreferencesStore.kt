package com.ocd.screenprotector.core

import android.content.Context
import android.hardware.Sensor
import android.hardware.SensorManager
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableFloatStateOf
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import androidx.compose.ui.graphics.Color

enum class OutlineColorOption(val key: String, val label: String, val color: Color) {
    WHITE("white", "纯白", Color(0xFFFFFFFF)),
    NEON_GREEN("neon_green", "荧光绿", Color(0xFF22FF88)),
    RED("red", "红", Color(0xFFFF3D3D));

    companion object {
        fun fromKey(key: String?): OutlineColorOption =
            entries.firstOrNull { it.key == key } ?: WHITE
    }
}

enum class TriggerMode(val key: String, val title: String, val shortHint: String) {
    VOLUME_KEY("volume_key", "按任意音量键", "按任意音量键 显隐线条（纯黑查灰）"),
    DESK_TAP("desk_tap", "轻敲桌面两下", "轻敲桌面两下 显隐线条（纯黑查灰）"),
    NONE("none", "仅一屏贴膜（不切换）", "一屏直接清灰与对位");

    companion object {
        fun fromKey(key: String?): TriggerMode =
            entries.firstOrNull { it.key == key } ?: VOLUME_KEY
    }
}

data class DeviceCapabilities(
    val supportsAccelerometer: Boolean,
    val supportsLevelOverlay: Boolean
) {
    val availableTriggerModes: List<TriggerMode>
        get() = buildList {
            add(TriggerMode.VOLUME_KEY)
            if (supportsAccelerometer) add(TriggerMode.DESK_TAP)
            add(TriggerMode.NONE)
        }

    companion object {
        fun detect(context: Context): DeviceCapabilities {
            val sm = context.getSystemService(Context.SENSOR_SERVICE) as? SensorManager
            val hasAccel = sm?.getDefaultSensor(Sensor.TYPE_ACCELEROMETER) != null
            val hasGravityOrAccel = sm?.getDefaultSensor(Sensor.TYPE_GRAVITY) != null || hasAccel
            return DeviceCapabilities(
                supportsAccelerometer = hasAccel,
                supportsLevelOverlay = hasGravityOrAccel
            )
        }
    }
}

class PreferencesStore(context: Context) {
    private val prefs = context.getSharedPreferences("ocd_screen_protector_prefs", Context.MODE_PRIVATE)
    val capabilities: DeviceCapabilities = DeviceCapabilities.detect(context)

    var outlineColor by mutableStateOf(OutlineColorOption.fromKey(prefs.getString("outline_color", null)))
        private set

    var lineWidthPx by mutableIntStateOf(
        prefs.getInt("line_width_px", 2).let { if (it in 1..3) it else 2 }
    )
        private set

    var showLevelOverlay by mutableStateOf(
        if (capabilities.supportsLevelOverlay) prefs.getBoolean("show_level", false) else false
    )
        private set

    var showCenterAxis by mutableStateOf(prefs.getBoolean("show_center_axis", false))
        private set

    var autoMaxBrightness by mutableStateOf(prefs.getBoolean("auto_max_brightness", true))
        private set

    var insetOffsetPx by mutableIntStateOf(prefs.getInt("inset_offset_px", 0).coerceIn(0, 6))
        private set

    var manualCornerOverride by mutableStateOf(prefs.getBoolean("manual_corner_override", false))
        private set

    var manualCornerRadiusPx by mutableFloatStateOf(prefs.getFloat("manual_corner_radius_px", 90f))
        private set

    var enableScreenPinning by mutableStateOf(prefs.getBoolean("enable_screen_pinning", false))
        private set

    var triggerMode by mutableStateOf(
        TriggerMode.fromKey(prefs.getString("trigger_mode", null)).let { parsed ->
            if (capabilities.availableTriggerModes.contains(parsed)) parsed else TriggerMode.VOLUME_KEY
        }
    )
        private set

    fun updateOutlineColor(value: OutlineColorOption) {
        outlineColor = value
        prefs.edit().putString("outline_color", value.key).apply()
    }

    fun updateLineWidthPx(value: Int) {
        val clamped = value.coerceIn(1, 3)
        lineWidthPx = clamped
        prefs.edit().putInt("line_width_px", clamped).apply()
    }

    fun updateShowLevelOverlay(value: Boolean) {
        val safe = if (capabilities.supportsLevelOverlay) value else false
        showLevelOverlay = safe
        prefs.edit().putBoolean("show_level", safe).apply()
    }

    fun updateShowCenterAxis(value: Boolean) {
        showCenterAxis = value
        prefs.edit().putBoolean("show_center_axis", value).apply()
    }

    fun updateAutoMaxBrightness(value: Boolean) {
        autoMaxBrightness = value
        prefs.edit().putBoolean("auto_max_brightness", value).apply()
    }

    fun updateInsetOffsetPx(value: Int) {
        val clamped = value.coerceIn(0, 6)
        insetOffsetPx = clamped
        prefs.edit().putInt("inset_offset_px", clamped).apply()
    }

    fun updateManualCornerOverride(value: Boolean) {
        manualCornerOverride = value
        prefs.edit().putBoolean("manual_corner_override", value).apply()
    }

    fun updateManualCornerRadiusPx(value: Float) {
        val clamped = value.coerceIn(0f, 240f)
        manualCornerRadiusPx = clamped
        prefs.edit().putFloat("manual_corner_radius_px", clamped).apply()
    }

    fun updateEnableScreenPinning(value: Boolean) {
        enableScreenPinning = value
        prefs.edit().putBoolean("enable_screen_pinning", value).apply()
    }

    fun updateTriggerMode(value: TriggerMode) {
        val safe = if (capabilities.availableTriggerModes.contains(value)) value else TriggerMode.VOLUME_KEY
        triggerMode = safe
        prefs.edit().putString("trigger_mode", safe.key).apply()
    }

    fun resetAdvancedCalibration(defaultRadiusPx: Float) {
        updateInsetOffsetPx(0)
        updateManualCornerOverride(false)
        updateManualCornerRadiusPx(defaultRadiusPx)
    }
}
