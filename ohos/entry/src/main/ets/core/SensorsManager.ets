import { sensor } from '@kit.SensorServiceKit';

export interface LevelReading {
  rollDeg: number;
  pitchDeg: number;
  isLevel: boolean;
}

/**
 * 鸿蒙原生加速度计管理：同时支持十字水平仪倾角解算与轻敲桌面两下免触控切换。
 */
export class OhosSensorsManager {
  private levelActive: boolean = false;
  private tapActive: boolean = false;
  private rollDeg: number = 0;
  private pitchDeg: number = 0;

  private gravityZ: number = 9.81;
  private tapInitialized: boolean = false;
  private firstTapMs: number | null = null;
  private lastPeakMs: number = 0;
  private cooldownUntilMs: number = 0;

  private onLevelUpdate: ((reading: LevelReading) => void) | null = null;
  private onDoubleTap: (() => void) | null = null;

  start(
    enableLevel: boolean,
    enableDeskTap: boolean,
    onLevel: (reading: LevelReading) => void,
    onTap: () => void
  ): void {
    this.stop();
    this.levelActive = enableLevel;
    this.tapActive = enableDeskTap;
    this.onLevelUpdate = onLevel;
    this.onDoubleTap = onTap;
    this.tapInitialized = false;
    this.firstTapMs = null;
    this.lastPeakMs = 0;
    this.cooldownUntilMs = Date.now() + 400;

    if (!enableLevel && !enableDeskTap) {
      return;
    }

    try {
      sensor.on(
        sensor.SensorId.ACCELEROMETER,
        (data: sensor.AccelerometerResponse) => {
          this.handleAccelerometer(data.x, data.y, data.z);
        },
        { interval: enableDeskTap ? 16_000_000 : 33_000_000 }
      );
    } catch (_err) {
      // 模拟器或无传感器设备静默降级
    }
  }

  stop(): void {
    if (!this.levelActive && !this.tapActive) {
      return;
    }
    this.levelActive = false;
    this.tapActive = false;
    this.onLevelUpdate = null;
    this.onDoubleTap = null;
    try {
      sensor.off(sensor.SensorId.ACCELEROMETER);
    } catch (_err) {
      // 忽略重复解绑
    }
  }

  private handleAccelerometer(ax: number, ay: number, az: number): void {
    if (this.levelActive && this.onLevelUpdate) {
      const rawRoll = Math.atan2(ax, Math.sqrt(ay * ay + az * az)) * 180 / Math.PI;
      const rawPitch = Math.atan2(ay, Math.sqrt(ax * ax + az * az)) * 180 / Math.PI;
      const alpha = 0.22;
      this.rollDeg += (rawRoll - this.rollDeg) * alpha;
      this.pitchDeg += (rawPitch - this.pitchDeg) * alpha;
      const tilt = Math.hypot(this.rollDeg, this.pitchDeg);
      this.onLevelUpdate({
        rollDeg: this.rollDeg,
        pitchDeg: this.pitchDeg,
        isLevel: tilt <= 0.6
      });
    }

    if (this.tapActive && this.onDoubleTap) {
      const now = Date.now();
      if (!this.tapInitialized) {
        this.gravityZ = az;
        this.tapInitialized = true;
        return;
      }

      this.gravityZ = 0.85 * this.gravityZ + 0.15 * az;
      const linearZ = Math.abs(az - this.gravityZ);

      if (Math.abs(ax) + Math.abs(ay) > 6.2) {
        this.firstTapMs = null;
        return;
      }
      if (now < this.cooldownUntilMs) {
        return;
      }

      if (linearZ > 2.3 && (now - this.lastPeakMs) > 130) {
        this.lastPeakMs = now;
        if (this.firstTapMs !== null) {
          const interval = now - this.firstTapMs;
          if (interval >= 130 && interval <= 480) {
            this.firstTapMs = null;
            this.cooldownUntilMs = now + 650;
            this.onDoubleTap();
          } else {
            this.firstTapMs = now;
          }
        } else {
          this.firstTapMs = now;
        }
      } else if (this.firstTapMs !== null && (now - this.firstTapMs) > 500) {
        this.firstTapMs = null;
      }
    }
  }
}
