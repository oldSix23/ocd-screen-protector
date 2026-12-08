import Foundation

/// 统一免触控触发总线：
/// - 根据用户偏好启用主触发源（音量键 / 敲桌面 / 离线语音）；
/// - 同时始终监听 Action Button 快捷指令通知（任何模式下按实体操作按钮都可瞬切轮廓）。
@MainActor
final class TriggerHub: ObservableObject {
    @Published private(set) var voiceStatus: VoiceTriggerStatus = .idle

    #if SIDELOAD_BUILD
    private let volumeTrigger = VolumeKeyTrigger()
    #endif
    private let deskTapTrigger = DeskTapTrigger()
    private let voiceTrigger = OfflineVoiceTrigger()
    private var actionButtonObserver: NSObjectProtocol?

    func start(
        mode: ActiveTriggerMode,
        onToggleOutline: @escaping () -> Void,
        onExit: @escaping () -> Void
    ) {
        stop()

        // 始终监听 Action Button AppIntent 通知，支持实体操作按钮与主触发方式并行工作
        actionButtonObserver = NotificationCenter.default.addObserver(
            forName: .ocdActionButtonToggleOutline,
            object: nil,
            queue: .main
        ) { _ in
            MainActor.assumeIsolated {
                onToggleOutline()
            }
        }

        switch mode {
        case .volumeKey:
            #if SIDELOAD_BUILD
            volumeTrigger.start(onToggle: onToggleOutline, onExit: onExit)
            #endif
        case .deskTap:
            deskTapTrigger.start(onToggle: onToggleOutline)
        case .offlineVoice:
            voiceTrigger.start(
                onToggle: onToggleOutline,
                onExit: onExit,
                onStatusChange: { [weak self] status in
                    self?.voiceStatus = status
                }
            )
        case .none:
            break
        }
    }

    func stop() {
        if let observer = actionButtonObserver {
            NotificationCenter.default.removeObserver(observer)
            actionButtonObserver = nil
        }
        #if SIDELOAD_BUILD
        volumeTrigger.stop()
        #endif
        deskTapTrigger.stop()
        voiceTrigger.stop()
        voiceStatus = .idle
    }
}
