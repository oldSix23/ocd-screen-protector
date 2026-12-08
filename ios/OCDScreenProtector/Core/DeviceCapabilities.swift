import CoreMotion
import Foundation

/// 平台 × 分发渠道 × 设备硬件 能力裁剪中心。
/// UI 层严格依据此结构体决定显隐：不支持的能力不展示任何开关或入口。
struct DeviceCapabilities {
    let channel: BuildChannel
    let supportsVolumeKeyTrigger: Bool
    let supportsAccelerometer: Bool
    let supportsLevelOverlay: Bool
    let supportsActionButton: Bool
    let hasHardwareCornerRadiusAPI: Bool

    @MainActor
    static let current: DeviceCapabilities = {
        let motion = CMMotionManager()
        let channel = BuildChannel.current
        let machine = ScreenGeometry.machineIdentifier

        let hasHardwareRadius: Bool
        #if SIDELOAD_BUILD
        hasHardwareRadius = ScreenGeometry.readPrivateDisplayCornerRadius() > 0
        #else
        hasHardwareRadius = false
        #endif

        return DeviceCapabilities(
            channel: channel,
            supportsVolumeKeyTrigger: channel == .sideload,
            supportsAccelerometer: motion.isAccelerometerAvailable,
            supportsLevelOverlay: motion.isDeviceMotionAvailable,
            supportsActionButton: Self.detectActionButtonSupport(machine: machine),
            hasHardwareCornerRadiusAPI: hasHardwareRadius
        )
    }()

    /// 当前设备与构建变体下所有合法可用的免触控切换方式。
    var availableTriggerModes: [ActiveTriggerMode] {
        var modes: [ActiveTriggerMode] = []
        if supportsVolumeKeyTrigger {
            modes.append(.volumeKey)
        }
        if supportsAccelerometer {
            modes.append(.deskTap)
        }
        modes.append(.none)
        return modes
    }

    /// 默认开箱即用的最优免触控切换方式。
    var defaultTriggerMode: ActiveTriggerMode {
        if supportsVolumeKeyTrigger {
            return .volumeKey
        }
        if supportsAccelerometer {
            return .deskTap
        }
        return .none
    }

    /// 识别带有侧边实体 Action Button（操作按钮）的 iPhone 机型：
    /// iPhone 15 Pro / Pro Max (iPhone16,1 / iPhone16,2)、iPhone 16 全系 (iPhone17,*) 及之后机型。
    private static func detectActionButtonSupport(machine: String) -> Bool {
        guard machine.hasPrefix("iPhone") else { return false }
        let suffix = machine.dropFirst("iPhone".count)
        let parts = suffix.split(separator: ",")
        guard let major = parts.first.flatMap({ Int($0) }) else { return false }
        return major >= 16
    }
}
