import UIKit

enum TopCutoutStyle: Equatable {
    case none
    case dynamicIsland(width: CGFloat, height: CGFloat, topOffset: CGFloat)
    case notch(width: CGFloat, height: CGFloat)
}

/// 屏幕真实几何参数引擎（R 角曲率 / 灵动岛与刘海轮廓 / 真实 PPI 与毫米换算）。
struct ScreenGeometry {
    let machineId: String
    let screenCornerRadius: CGFloat
    let ppi: CGFloat
    let displayScale: CGFloat

    static var machineIdentifier: String {
        var systemInfo = utsname()
        uname(&systemInfo)
        let mirror = Mirror(reflecting: systemInfo.machine)
        let id = mirror.children.reduce(into: "") { partial, element in
            guard let value = element.value as? Int8, value != 0 else { return }
            partial.append(Character(UnicodeScalar(UInt8(value))))
        }
        return id
    }

    #if SIDELOAD_BUILD
    /// 侧载版直读 UIKit 真实硬件圆角半径（任意 iPhone 100% 精准）。
    @MainActor
    static func readPrivateDisplayCornerRadius() -> CGFloat {
        let key = ["_display", "Corner", "Radius"].joined()
        if let value = UIScreen.main.value(forKey: key) as? CGFloat, value > 0 {
            return value
        }
        return 0
    }
    #endif

    /// 稳定读取当前窗口的物理顶部安全区高度（即使在隐藏状态栏的全屏贴膜态下也不会归零）。
    @MainActor
    static func currentWindowSafeAreaTop(fallback: CGFloat) -> CGFloat {
        let windowTop = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap { $0.windows }
            .first(where: { $0.isKeyWindow })?.safeAreaInsets.top
            ?? UIApplication.shared.connectedScenes
                .compactMap { $0 as? UIWindowScene }
                .flatMap { $0.windows }
                .first?.safeAreaInsets.top
            ?? 0
        return max(windowTop, fallback)
    }

    @MainActor
    static func resolve(safeAreaTop: CGFloat, displayScale: CGFloat) -> ScreenGeometry {
        let machine = machineIdentifier

        let cornerRadius: CGFloat = {
            #if SIDELOAD_BUILD
            let direct = readPrivateDisplayCornerRadius()
            if direct > 0 {
                return direct
            }
            #endif
            return fallbackCornerRadius(machine: machine, safeAreaTop: safeAreaTop)
        }()

        let ppi = lookupPPI(machine: machine, displayScale: displayScale)
        return ScreenGeometry(
            machineId: machine,
            screenCornerRadius: cornerRadius,
            ppi: ppi,
            displayScale: max(displayScale, 1.0)
        )
    }

    /// 通用检测灵动岛 / 刘海几何轮廓（不依赖逐机型静态图片）。
    func cutoutStyle(safeAreaTop: CGFloat, verticalAdjustPt: CGFloat = 0) -> TopCutoutStyle {
        if safeAreaTop >= 59 {
            // iPhone 14 Pro / 15 全系 / 16 全系及后续灵动岛机型
            // 16 Pro / Pro Max (safeAreaTop >= 62) 灵动岛距顶部约 14pt，14 Pro/15/16 约 11.33pt
            let baseOffset: CGFloat = safeAreaTop >= 62 ? 14.0 : 11.33
            return .dynamicIsland(
                width: 126.0,
                height: 37.0,
                topOffset: max(4.0, baseOffset + verticalAdjustPt)
            )
        } else if safeAreaTop >= 44 {
            // 刘海屏机型：iPhone 13/14 系列窄刘海约 162pt，X/XS/11/12 宽刘海约 209pt
            let isNarrowNotch = machineId.hasPrefix("iPhone14,")
                || machineId.hasPrefix("iPhone15,")
                || machineId == "iPhone17,5"
            return .notch(
                width: isNarrowNotch ? 162.0 : 209.0,
                height: 31.0
            )
        } else {
            return .none
        }
    }

    /// 物理像素 -> 逻辑点（pt），确保精确对齐物理像素网格。
    func points(forPhysicalPixels px: CGFloat) -> CGFloat {
        px / displayScale
    }

    /// 物理像素 -> 毫米（mm）。
    func millimeters(forPhysicalPixels px: CGFloat) -> CGFloat {
        (px / ppi) * 25.4
    }

    private static func fallbackCornerRadius(machine: String, safeAreaTop: CGFloat) -> CGFloat {
        let exactTable: [String: CGFloat] = [
            // iPhone 16 Pro / 16 Pro Max
            "iPhone17,1": 62.0, "iPhone17,2": 62.0,
            // iPhone 16 / 16 Plus / 16e
            "iPhone17,3": 55.0, "iPhone17,4": 55.0, "iPhone17,5": 47.33,
            // iPhone 15 Pro / 15 Pro Max / 15 / 15 Plus
            "iPhone16,1": 55.0, "iPhone16,2": 55.0,
            "iPhone15,4": 55.0, "iPhone15,5": 55.0,
            // iPhone 14 Pro / 14 Pro Max / 14 / 14 Plus
            "iPhone15,2": 55.0, "iPhone15,3": 55.0,
            "iPhone14,7": 47.33, "iPhone14,8": 53.33,
            // iPhone 13 系列
            "iPhone14,4": 44.0, "iPhone14,5": 47.33,
            "iPhone14,2": 47.33, "iPhone14,3": 53.33,
            // iPhone 12 系列
            "iPhone13,1": 44.0, "iPhone13,2": 47.33,
            "iPhone13,3": 47.33, "iPhone13,4": 53.33,
            // iPhone 11 / XR / XS / X
            "iPhone12,1": 41.5, "iPhone12,3": 39.0, "iPhone12,5": 39.0,
            "iPhone11,8": 41.5, "iPhone11,2": 39.0, "iPhone11,4": 39.0, "iPhone11,6": 39.0,
            "iPhone10,3": 39.0, "iPhone10,6": 39.0
        ]
        if let mapped = exactTable[machine] {
            return mapped
        }
        // 新机型与模拟器安全兜底
        if safeAreaTop >= 62 { return 62.0 }
        if safeAreaTop >= 59 { return 55.0 }
        if safeAreaTop >= 44 { return 47.33 }
        return 0.0
    }

    private static func lookupPPI(machine: String, displayScale: CGFloat) -> CGFloat {
        // 12 mini / 13 mini: 476 ppi
        if machine == "iPhone13,1" || machine == "iPhone14,4" {
            return 476.0
        }
        // X / XS / XS Max / 11 Pro / 11 Pro Max: 458 ppi
        if machine.hasPrefix("iPhone10,3") || machine.hasPrefix("iPhone10,6")
            || machine == "iPhone11,2" || machine == "iPhone11,4" || machine == "iPhone11,6"
            || machine == "iPhone12,3" || machine == "iPhone12,5" {
            return 458.0
        }
        // @2x LCD 机型（XR / 11 / SE）: 326 ppi
        if displayScale <= 2.0 {
            return 326.0
        }
        // 12 / 13 / 14 / 15 / 16 及后续 OLED 机型标准 460 ppi
        return 460.0
    }
}
