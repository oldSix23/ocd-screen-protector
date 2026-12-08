import Foundation

/// 统一免触控触发总线：依据当前渠道与用户偏好自动装配底层触发器。
@MainActor
final class TriggerHub: ObservableObject {
    #if SIDELOAD_BUILD
    private let volumeTrigger = VolumeKeyTrigger()
    #endif
    private let deskTapTrigger = DeskTapTrigger()

    func start(
        mode: ActiveTriggerMode,
        onToggleOutline: @escaping () -> Void,
        onExit: @escaping () -> Void
    ) {
        stop()

        switch mode {
        case .volumeKey:
            #if SIDELOAD_BUILD
            volumeTrigger.start(onToggle: onToggleOutline, onExit: onExit)
            #endif
        case .deskTap:
            deskTapTrigger.start(onToggle: onToggleOutline)
        case .none:
            break
        }
    }

    func stop() {
        #if SIDELOAD_BUILD
        volumeTrigger.stop()
        #endif
        deskTapTrigger.stop()
    }
}
