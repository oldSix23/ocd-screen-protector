#if SIDELOAD_BUILD
import AVFoundation
import MediaPlayer
import UIKit

/// 仅在侧载构型（`SIDELOAD_BUILD`）编入：
/// 监听任意音量键短按（或音量变化）显隐对位轮廓线，1.2 秒内连按 3 次退出贴膜模式。
/// 优化策略：以用户当前系统音量作为锚点，正常区间（12%~88%）进入时不改动音量、无音量跳变；
/// 仅当处于 0% 静音底边或 100% 满音量顶边时，才微调一小格留出按键检测余量，退出时自动还原。
@MainActor
final class VolumeKeyTrigger {
    private let audioSession = AVAudioSession.sharedInstance()
    private var volumeObservation: NSKeyValueObservation?
    private var hiddenVolumeView: MPVolumeView?

    private var savedInitialVolume: Float?
    private var anchorVolume: Float = 0.5
    private var ignoreUntilTime: TimeInterval = 0
    private var recentPressTimestamps: [TimeInterval] = []
    private var isRunning = false

    private var onToggle: (() -> Void)?
    private var onExit: (() -> Void)?

    func start(onToggle: @escaping () -> Void, onExit: @escaping () -> Void) {
        guard !isRunning else { return }
        self.isRunning = true
        self.onToggle = onToggle
        self.onExit = onExit
        self.recentPressTimestamps.removeAll()

        do {
            try audioSession.setCategory(.ambient, options: [.mixWithOthers])
            try audioSession.setActive(true)
        } catch {
            // 音频会话激活失败时保持静默，不阻断贴膜主流程
        }

        let initial = audioSession.outputVolume
        savedInitialVolume = initial

        // 仅在极端边界（静音或满音量）微移一小格，正常区间直接沿用原音量避免进入时突然跳音量
        if initial < 0.12 {
            anchorVolume = 0.12
        } else if initial > 0.88 {
            anchorVolume = 0.88
        } else {
            anchorVolume = initial
        }

        mountHiddenVolumeView()

        let needsBoundaryNudge = abs(initial - anchorVolume) > 0.005
        if needsBoundaryNudge {
            ignoreUntilTime = CACurrentMediaTime() + 0.35
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) { [weak self] in
                guard let self, self.isRunning else { return }
                self.setSystemVolumeSilently(self.anchorVolume)
            }
        } else {
            ignoreUntilTime = CACurrentMediaTime() + 0.12
        }

        volumeObservation = audioSession.observe(\.outputVolume, options: [.new]) { [weak self] _, change in
            guard let newVolume = change.newValue else { return }
            Task { @MainActor [weak self] in
                self?.handleVolumeChanged(newVolume)
            }
        }
    }

    func stop() {
        guard isRunning else { return }
        isRunning = false
        volumeObservation?.invalidate()
        volumeObservation = nil
        onToggle = nil
        onExit = nil
        recentPressTimestamps.removeAll()

        if let original = savedInitialVolume {
            if abs(audioSession.outputVolume - original) > 0.005 {
                setSystemVolumeSilently(original)
            }
            savedInitialVolume = nil
        }

        let viewToRemove = hiddenVolumeView
        hiddenVolumeView = nil
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
            viewToRemove?.removeFromSuperview()
        }

        try? audioSession.setActive(false, options: [.notifyOthersOnDeactivation])
    }

    private func handleVolumeChanged(_ newVolume: Float) {
        guard isRunning else { return }
        let now = CACurrentMediaTime()
        if now < ignoreUntilTime { return }
        if abs(newVolume - anchorVolume) < 0.005 { return }

        // 触发后立即回拉到用户的锚点音量，保证连续按音量+或音量-都稳定可测
        ignoreUntilTime = now + 0.18
        setSystemVolumeSilently(anchorVolume)

        // 记录 1.2 秒内的连按次数：连按 3 次直接退出，单次按立刻显隐轮廓
        recentPressTimestamps = recentPressTimestamps.filter { now - $0 <= 1.2 }
        recentPressTimestamps.append(now)

        let generator = UIImpactFeedbackGenerator(style: .light)
        generator.impactOccurred()

        if recentPressTimestamps.count >= 3 {
            recentPressTimestamps.removeAll()
            onExit?()
        } else {
            onToggle?()
        }
    }

    private func mountHiddenVolumeView() {
        let volumeView = MPVolumeView(frame: CGRect(x: -1000, y: -1000, width: 1, height: 1))
        volumeView.alpha = 0.01
        volumeView.isUserInteractionEnabled = false

        let keyWindow = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap { $0.windows }
            .first(where: { $0.isKeyWindow })
            ?? UIApplication.shared.connectedScenes
                .compactMap { $0 as? UIWindowScene }
                .flatMap { $0.windows }
                .first

        keyWindow?.addSubview(volumeView)
        hiddenVolumeView = volumeView
    }

    private func setSystemVolumeSilently(_ value: Float) {
        guard let slider = hiddenVolumeView?.subviews.compactMap({ $0 as? UISlider }).first else {
            return
        }
        slider.setValue(min(max(value, 0.0), 1.0), animated: false)
        slider.sendActions(for: .touchUpInside)
    }
}
#endif
