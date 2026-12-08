import CoreMotion
import UIKit

/// 高精度十字水平仪传感器管理器（基于 CoreMotion 低通滤波，30Hz 顺滑采样）。
@MainActor
final class LevelMotionManager: ObservableObject {
    @Published private(set) var rollDegrees: Double = 0
    @Published private(set) var pitchDegrees: Double = 0
    @Published private(set) var isLevel: Bool = false

    private let motionManager = CMMotionManager()
    private var isRunning = false
    private var lastHapticTime: TimeInterval = 0

    func start() {
        guard !isRunning, motionManager.isDeviceMotionAvailable else { return }
        isRunning = true
        motionManager.deviceMotionUpdateInterval = 1.0 / 30.0
        motionManager.startDeviceMotionUpdates(to: .main) { [weak self] motion, _ in
            guard let motion else { return }
            MainActor.assumeIsolated {
                guard let self else { return }
                let attitude = motion.attitude
                let rawRoll = attitude.roll * 180.0 / .pi
                let rawPitch = attitude.pitch * 180.0 / .pi

                // 一阶低通滤波消除高频抖动
                let alpha = 0.22
                self.rollDegrees += (rawRoll - self.rollDegrees) * alpha
                self.pitchDegrees += (rawPitch - self.pitchDegrees) * alpha

                let tilt = hypot(self.rollDegrees, self.pitchDegrees)
                let nowLevel = tilt <= 0.6

                if nowLevel && !self.isLevel {
                    let now = CACurrentMediaTime()
                    if now - self.lastHapticTime > 1.5 {
                        let generator = UIImpactFeedbackGenerator(style: .light)
                        generator.impactOccurred()
                        self.lastHapticTime = now
                    }
                }
                self.isLevel = nowLevel
            }
        }
    }

    func stop() {
        guard isRunning else { return }
        motionManager.stopDeviceMotionUpdates()
        isRunning = false
    }
}
