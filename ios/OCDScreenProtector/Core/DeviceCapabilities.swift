import CoreMotion
import Foundation
import Speech

/// 平台 × 分发渠道 × 设备硬件 能力裁剪中心。
/// UI 层严格依据此结构体决定显隐：不支持的能力不展示任何开关或入口。
struct DeviceCapabilities {
    let channel: BuildChannel
    let supportsVolumeKeyTrigger: Bool
    let supportsAccelerometer: Bool
    let supportsLevelOverlay: Bool
    let supportsVoiceTrigger: Bool
    let supportsActionButton: Bool
    let hasHardwareCornerRadiusAPI: Bool

    @MainActor
    static let current: DeviceCapabilities = {
        let motion = CMMotionManager()
        let channel = BuildChannel.current
        let machine = ScreenGeometry.machineIdentifier
        let hasSpeech = (SFSpeechRecognizer(locale: Locale(identifier: "zh-CN")) ?? SFSpeechRecognizer()) != nil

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
            supportsVoiceTrigger: hasSpeech,
            supportsActionButton: Self.detectActionButtonSupport(machine: machine),
            hasHardwareCornerRadiusAPI: hasHardwareRadius
        )
    }()

    /// 当前设备与构建变体下所有合法可用的免触控切换方式。
    /// 侧载版同步开放离线语音与敲桌面，方便提前真机验证未来上架版效果。
    var availableTriggerModes: [ActiveTriggerMode] {
        var modes: [ActiveTriggerMode] = []
        if supportsVolumeKeyTrigger {
            modes.append(.volumeKey)
        }
        if supportsAccelerometer {
            modes.append(.deskTap)
        }
        if supportsVoiceTrigger {
            modes.append(.offlineVoice)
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
        if supportsVoiceTrigger {
            return .offlineVoice
        }
        return .none
    }

    /// 识别带有侧边实体 Action Button（操作按钮）的机型（iPhone 15 Pro 及之后支持机型）。
    private static func detectActionButtonSupport(machine: String) -> Bool {
        guard machine.hasPrefix("iPhone") else { return false }
        let suffix = machine.dropFirst("iPhone".count)
        let parts = suffix.split(separator: ",")
        guard let major = parts.first.flatMap({ Int($0) }) else { return false }
        return major >= 16
    }
}
