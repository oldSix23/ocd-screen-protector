package com.ocd.screenprotector.core

import android.content.Context
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.os.SystemClock
import kotlin.math.abs
import kotlin.math.atan2
import kotlin.math.hypot
import kotlin.math.sqrt

/**
 * 水平仪倾角传感器（低通滤波计算 Roll/Pitch 角度，≤ 0.6° 判定已水平）。
 */
class LevelSensorMonitor(
    context: Context,
    private val onUpdate: (rollDeg: Double, pitchDeg: Double, isLevel: Boolean) -> Unit
) : SensorEventListener {
    private val sensorManager = context.getSystemService(Context.SENSOR_SERVICE) as? SensorManager
    private var running = false
    private var rollDeg = 0.0
    private var pitchDeg = 0.0

    fun start() {
        if (running) return
        val sm = sensorManager ?: return
        val sensor = sm.getDefaultSensor(Sensor.TYPE_GRAVITY)
            ?: sm.getDefaultSensor(Sensor.TYPE_ACCELEROMETER)
            ?: return
        running = true
        sm.registerListener(this, sensor, SensorManager.SENSOR_DELAY_UI)
    }

    fun stop() {
        if (!running) return
        running = false
        sensorManager?.unregisterListener(this)
    }

    override fun onSensorChanged(event: SensorEvent?) {
        val values = event?.values ?: return
        val ax = values[0].toDouble()
        val ay = values[1].toDouble()
        val az = values[2].toDouble()

        val rawRoll = Math.toDegrees(atan2(ax, sqrt(ay * ay + az * az)))
        val rawPitch = Math.toDegrees(atan2(ay, sqrt(ax * ax + az * az)))

        val alpha = 0.22
        rollDeg += (rawRoll - rollDeg) * alpha
        pitchDeg += (rawPitch - pitchDeg) * alpha

        val isLevel = hypot(rollDeg, pitchDeg) <= 0.6
        onUpdate(rollDeg, pitchDeg, isLevel)
    }

    override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) = Unit
}

/**
 * 轻敲桌面/中框两下检测（加速度计 Z 轴高通滤波双击脉冲）。
 */
class DeskTapMonitor(
    context: Context,
    private val onDoubleTap: () -> Unit
) : SensorEventListener {
    private val sensorManager = context.getSystemService(Context.SENSOR_SERVICE) as? SensorManager
    private var running = false
    private var gravityZ = 9.81f
    private var initialized = false
    private var firstTapMs: Long? = null
    private var lastPeakMs = 0L
    private var cooldownUntilMs = 0L

    fun start() {
        if (running) return
        val sm = sensorManager ?: return
        val accel = sm.getDefaultSensor(Sensor.TYPE_ACCELEROMETER) ?: return
        running = true
        initialized = false
        firstTapMs = null
        lastPeakMs = 0L
        cooldownUntilMs = SystemClock.elapsedRealtime() + 400L
        sm.registerListener(this, accel, SensorManager.SENSOR_DELAY_GAME)
    }

    fun stop() {
        if (!running) return
        running = false
        sensorManager?.unregisterListener(this)
        firstTapMs = null
    }

    override fun onSensorChanged(event: SensorEvent?) {
        val v = event?.values ?: return
        val now = SystemClock.elapsedRealtime()
        if (!initialized) {
            gravityZ = v[2]
            initialized = true
            return
        }

        gravityZ = 0.85f * gravityZ + 0.15f * v[2]
        val linearZ = abs(v[2] - gravityZ)

        // 机身处于明显倾斜或拿起晃动时忽略
        if (abs(v[0]) + abs(v[1]) > 6.2f) {
            firstTapMs = null
            return
        }

        if (now < cooldownUntilMs) return

        // 阈值约 2.3 m/s²（约 0.24g）
        if (linearZ > 2.3f && (now - lastPeakMs) > 130L) {
            lastPeakMs = now
            val first = firstTapMs
            if (first != null) {
                val interval = now - first
                if (interval in 130L..480L) {
                    firstTapMs = null
                    cooldownUntilMs = now + 650L
                    onDoubleTap()
                } else {
                    firstTapMs = now
                }
            } else {
                firstTapMs = now
            }
        } else {
            val first = firstTapMs
            if (first != null && (now - first) > 500L) {
                firstTapMs = null
            }
        }
    }

    override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) = Unit
}
