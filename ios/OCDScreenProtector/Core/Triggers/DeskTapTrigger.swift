import CoreMotion
import UIKit

/// 零权限免触控触发器：轻敲桌面或手机中框两下（加速度计 Z 轴高通滤波双脉冲识别）。
/// 全渠道可用（侧载版高级可选 / App Store 上架版默认主力）。
@MainActor
final class DeskTapTrigger {
    private let motionManager = CMMotionManager()
    private var isRunning = false
    private var gravityZ: Double = -1.0
    private var isInitializedGravity = false

    private var firstTapTime: TimeInterval?
    private var lastPeakTime: TimeInterval = 0
    private var cooldownUntil: TimeInterval = 0

    private var onToggle: (() -> Void)?

    func start(onToggle: @escaping () -> Void) {
        guard !isRunning, motionManager.isAccelerometerAvailable else { return }
        self.isRunning = true
        self.onToggle = onToggle
        self.isInitializedGravity = false
        self.firstTapTime = nil
        self.lastPeakTime = 0
        self.cooldownUntil = CACurrentMediaTime() + 0.4

        motionManager.accelerometerUpdateInterval = 1.0 / 60.0
        motionManager.startAccelerometerUpdates(to: .main) { [weak self] data, _ in
            guard let accel = data?.acceleration else { return }
            MainActor.assumeIsolated {
                self?.process(acceleration: accel)
            }
        }
    }

    func stop() {
        guard isRunning else { return }
        motionManager.stopAccelerometerUpdates()
        isRunning = false
        onToggle = nil
        firstTapTime = nil
    }

    private func process(acceleration: CMAcceleration) {
        guard isRunning else { return }
        let now = CACurrentMediaTime()

        if !isInitializedGravity {
            gravityZ = acceleration.z
            isInitializedGravity = true
            return
        }

        // 高通滤波剥离重力加速度，只保留瞬时垂直震动脉冲
        gravityZ = 0.85 * gravityZ + 0.15 * acceleration.z
        let linearZ = abs(acceleration.z - gravityZ)

        // 若手机处于较大倾斜或被拿起晃动状态，跳过检测防止误触发
        if abs(acceleration.x) + abs(acceleration.y) > 0.65 {
            firstTapTime = nil
            return
        }

        guard now >= cooldownUntil else { return }

        // 超过脉冲阈值且避开单次敲击的余震窗口（130ms）
        if linearZ > 0.24 && (now - lastPeakTime) > 0.13 {
            lastPeakTime = now

            if let first = firstTapTime {
                let interval = now - first
                if interval >= 0.13 && interval <= 0.48 {
                    firstTapTime = nil
                    cooldownUntil = now + 0.65
                    let generator = UIImpactFeedbackGenerator(style: .light)
                    generator.impactOccurred()
                    onToggle?()
                } else {
                    firstTapTime = now
                }
            } else {
                firstTapTime = now
            }
        } else if let first = firstTapTime, (now - first) > 0.50 {
            firstTapTime = nil
        }
    }
}
