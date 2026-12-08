import UIKit

/// 屏幕亮度与常亮安全托管器。
/// 保证进入贴膜/验收时自动拉高亮度并常亮，离开或切后台时 100% 恢复用户原亮度。
@MainActor
final class BrightnessGuard: ObservableObject {
    private var savedBrightness: CGFloat?
    private var isActive = false

    func activate(targetBrightness: CGFloat?, keepScreenAwake: Bool = true) {
        if keepScreenAwake {
            UIApplication.shared.isIdleTimerDisabled = true
        }
        guard let targetBrightness else {
            isActive = true
            return
        }
        let screen = currentScreen()
        if savedBrightness == nil {
            savedBrightness = screen.brightness
        }
        screen.brightness = min(max(targetBrightness, 0.1), 1.0)
        isActive = true
    }

    func restore() {
        UIApplication.shared.isIdleTimerDisabled = false
        if let original = savedBrightness {
            currentScreen().brightness = original
            savedBrightness = nil
        }
        isActive = false
    }

    private func currentScreen() -> UIScreen {
        let windowScene = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .first(where: { $0.activationState == .foregroundActive })
            ?? UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first
        return windowScene?.screen ?? UIScreen.main
    }
}
