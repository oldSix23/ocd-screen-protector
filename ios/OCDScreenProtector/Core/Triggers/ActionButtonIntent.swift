import AppIntents
import Foundation
import UIKit

extension Notification.Name {
    static let ocdActionButtonToggleOutline = Notification.Name("com.ocd.screenprotector.actionButtonToggleOutline")
}

/// iOS 16+ 原生 AppIntent：允许用户在「设置 → 操作按钮（Action Button）→ 快捷指令」中绑定本动作。
/// 当 App 处于贴膜前台态时，按下物理操作按钮即可无闪屏、免触碰一键切换「对位轮廓 ⇄ 100% 纯黑查灰」。
struct ToggleOutlineActionIntent: AppIntent {
    static var title: LocalizedStringResource = "显隐贴膜轮廓线"
    static var description = IntentDescription("在强迫症贴膜处于贴膜模式时，一键在「对位轮廓」与「100% 纯黑查灰」之间切换。")
    static var openAppWhenRun: Bool = false

    @MainActor
    func perform() async throws -> some IntentResult {
        let generator = UIImpactFeedbackGenerator(style: .light)
        generator.impactOccurred()
        NotificationCenter.default.post(name: .ocdActionButtonToggleOutline, object: nil)
        return .result()
    }
}

/// 自动将动作暴露给系统「快捷指令」与「操作按钮」列表，无需用户手工编排。
struct OCDAppShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: ToggleOutlineActionIntent(),
            phrases: [
                "用\(.applicationName)切换贴膜轮廓",
                "在\(.applicationName)切纯黑"
            ]
        )
    }
}
