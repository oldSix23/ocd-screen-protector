import SwiftUI

enum OutlineColorOption: String, CaseIterable, Identifiable {
    case white
    case neonGreen
    case red

    var id: String { rawValue }

    var label: String {
        switch self {
        case .white: return "纯白"
        case .neonGreen: return "荧光绿"
        case .red: return "红"
        }
    }

    var color: Color {
        switch self {
        case .white: return .white
        case .neonGreen: return Color(red: 0.13, green: 1.0, blue: 0.53)
        case .red: return Color(red: 1.0, green: 0.24, blue: 0.24)
        }
    }
}

enum ActiveTriggerMode: String, CaseIterable, Identifiable {
    case volumeKey
    case deskTap
    case offlineVoice
    case none

    var id: String { rawValue }

    var title: String {
        switch self {
        case .volumeKey: return "按任意音量键"
        case .deskTap: return "轻敲桌面两下"
        case .offlineVoice: return "离线语音口令"
        case .none: return "仅一屏贴膜（不切换）"
        }
    }

    var shortHint: String {
        switch self {
        case .volumeKey: return "按任意音量键 显隐线条（纯黑查灰）"
        case .deskTap: return "轻敲桌面两下 显隐线条（纯黑查灰）"
        case .offlineVoice: return "说「切换 / 黑屏 / 轮廓」显隐线条"
        case .none: return "一屏直接清灰与对位"
        }
    }
}

/// 本地持久化偏好。默认配置面向 90% 用户开箱即用，并依据 DeviceCapabilities 自动裁剪非法状态。
@MainActor
final class PreferencesStore: ObservableObject {
    private let defaults = UserDefaults.standard
    let capabilities: DeviceCapabilities

    @Published var outlineColor: OutlineColorOption {
        didSet { defaults.set(outlineColor.rawValue, forKey: Keys.outlineColor) }
    }

    @Published var lineWidthPx: Int {
        didSet { defaults.set(lineWidthPx, forKey: Keys.lineWidthPx) }
    }

    @Published var showLevelOverlay: Bool {
        didSet { defaults.set(showLevelOverlay, forKey: Keys.showLevelOverlay) }
    }

    @Published var showCenterAxis: Bool {
        didSet { defaults.set(showCenterAxis, forKey: Keys.showCenterAxis) }
    }

    @Published var autoMaxBrightness: Bool {
        didSet { defaults.set(autoMaxBrightness, forKey: Keys.autoMaxBrightness) }
    }

    @Published var insetOffsetPx: Int {
        didSet { defaults.set(insetOffsetPx, forKey: Keys.insetOffsetPx) }
    }

    @Published var manualCornerRadiusOverride: Bool {
        didSet { defaults.set(manualCornerRadiusOverride, forKey: Keys.manualCornerRadiusOverride) }
    }

    @Published var manualCornerRadiusPt: Double {
        didSet { defaults.set(manualCornerRadiusPt, forKey: Keys.manualCornerRadiusPt) }
    }

    @Published var cutoutVerticalAdjustPt: Double {
        didSet { defaults.set(cutoutVerticalAdjustPt, forKey: Keys.cutoutVerticalAdjustPt) }
    }

    @Published var triggerMode: ActiveTriggerMode {
        didSet { defaults.set(triggerMode.rawValue, forKey: Keys.triggerMode) }
    }

    init(capabilities: DeviceCapabilities? = nil) {
        let capabilities = capabilities ?? DeviceCapabilities.current
        self.capabilities = capabilities

        if let rawColor = defaults.string(forKey: Keys.outlineColor),
           let parsed = OutlineColorOption(rawValue: rawColor) {
            self.outlineColor = parsed
        } else {
            self.outlineColor = .white
        }

        let storedWidth = defaults.integer(forKey: Keys.lineWidthPx)
        self.lineWidthPx = [1, 2, 3].contains(storedWidth) ? storedWidth : 2

        let storedLevel = defaults.bool(forKey: Keys.showLevelOverlay)
        self.showLevelOverlay = capabilities.supportsLevelOverlay ? storedLevel : false

        self.showCenterAxis = defaults.bool(forKey: Keys.showCenterAxis)

        if defaults.object(forKey: Keys.autoMaxBrightness) == nil {
            self.autoMaxBrightness = true
        } else {
            self.autoMaxBrightness = defaults.bool(forKey: Keys.autoMaxBrightness)
        }

        let storedInset = defaults.integer(forKey: Keys.insetOffsetPx)
        self.insetOffsetPx = min(max(storedInset, 0), 6)

        self.manualCornerRadiusOverride = defaults.bool(forKey: Keys.manualCornerRadiusOverride)
        let storedRadius = defaults.double(forKey: Keys.manualCornerRadiusPt)
        self.manualCornerRadiusPt = storedRadius > 0 ? storedRadius : 55.0

        let storedAdjust = defaults.double(forKey: Keys.cutoutVerticalAdjustPt)
        self.cutoutVerticalAdjustPt = min(max(storedAdjust, -4.0), 4.0)

        if let rawTrigger = defaults.string(forKey: Keys.triggerMode),
           let parsed = ActiveTriggerMode(rawValue: rawTrigger),
           capabilities.availableTriggerModes.contains(parsed) {
            self.triggerMode = parsed
        } else {
            self.triggerMode = capabilities.defaultTriggerMode
        }
    }

    func resetAdvancedCalibration(defaultCornerRadius: CGFloat) {
        insetOffsetPx = 0
        manualCornerRadiusOverride = false
        manualCornerRadiusPt = Double(defaultCornerRadius)
        cutoutVerticalAdjustPt = 0.0
    }

    private enum Keys {
        static let outlineColor = "ocd.outlineColor"
        static let lineWidthPx = "ocd.lineWidthPx"
        static let showLevelOverlay = "ocd.showLevelOverlay"
        static let showCenterAxis = "ocd.showCenterAxis"
        static let autoMaxBrightness = "ocd.autoMaxBrightness"
        static let insetOffsetPx = "ocd.insetOffsetPx"
        static let manualCornerRadiusOverride = "ocd.manualCornerRadiusOverride"
        static let manualCornerRadiusPt = "ocd.manualCornerRadiusPt"
        static let cutoutVerticalAdjustPt = "ocd.cutoutVerticalAdjustPt"
        static let triggerMode = "ocd.triggerMode"
    }
}
