import SwiftUI
import UIKit

/// 全屏防误触吞噬层 + 硬件级精确「双指静止长按 1 秒」退出判定。
/// - 单指点击、擦拭拖动、除尘贴拍打、手掌大面积按压全部静默吞掉；
/// - 仅当 2 根手指同时静止按住屏幕 1.0 秒（期间任一手指位移超过 12pt 即立刻取消）才触发退出。
struct TwoFingerHoldExitOverlay: View {
    let holdDuration: TimeInterval
    let onExit: () -> Void

    @State private var holdProgress: CGFloat = 0

    init(holdDuration: TimeInterval = 1.0, onExit: @escaping () -> Void) {
        self.holdDuration = holdDuration
        self.onExit = onExit
    }

    var body: some View {
        ZStack {
            TwoFingerTouchCaptureView(
                holdDuration: holdDuration,
                progress: $holdProgress,
                onExit: onExit
            )
            .ignoresSafeArea()

            if holdProgress > 0.04 {
                VStack(spacing: 12) {
                    ZStack {
                        Circle()
                            .stroke(Color.white.opacity(0.18), lineWidth: 3)
                            .frame(width: 66, height: 66)

                        Circle()
                            .trim(from: 0, to: holdProgress)
                            .stroke(
                                Color(red: 0.13, green: 1.0, blue: 0.53),
                                style: StrokeStyle(lineWidth: 3.5, lineCap: .round)
                            )
                            .rotationEffect(.degrees(-90))
                            .frame(width: 66, height: 66)

                        Image(systemName: "lock.open.fill")
                            .font(.system(size: 20, weight: .semibold))
                            .foregroundStyle(.white.opacity(0.9))
                    }

                    Text("继续按住退出贴膜模式")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(.white.opacity(0.85))
                }
                .padding(.horizontal, 22)
                .padding(.vertical, 18)
                .background(Color.black.opacity(0.75), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .stroke(Color.white.opacity(0.16), lineWidth: 0.8)
                )
                .allowsHitTesting(false)
            }
        }
    }
}

private struct TwoFingerTouchCaptureView: UIViewRepresentable {
    let holdDuration: TimeInterval
    @Binding var progress: CGFloat
    let onExit: () -> Void

    func makeUIView(context: Context) -> TwoFingerGuardUIView {
        let view = TwoFingerGuardUIView()
        view.holdDuration = holdDuration
        view.onProgressChanged = { value in
            progress = value
        }
        view.onExitTriggered = onExit
        return view
    }

    func updateUIView(_ uiView: TwoFingerGuardUIView, context: Context) {
        uiView.holdDuration = holdDuration
        uiView.onExitTriggered = onExit
    }

    static func dismantleUIView(_ uiView: TwoFingerGuardUIView, coordinator: ()) {
        uiView.cleanup()
    }
}

private final class TwoFingerGuardUIView: UIView {
    var holdDuration: TimeInterval = 1.0
    var onProgressChanged: ((CGFloat) -> Void)?
    var onExitTriggered: (() -> Void)?

    private var activeTouchOrigins: [ObjectIdentifier: CGPoint] = [:]
    private var holdStartTime: CFTimeInterval?
    private var displayLink: CADisplayLink?
    private var invalidatedUntilAllLifted = false
    private let maxMovementTolerance: CGFloat = 12.0

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .clear
        isMultipleTouchEnabled = true
        isExclusiveTouch = true
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func willMove(toWindow newWindow: UIWindow?) {
        super.willMove(toWindow: newWindow)
        if newWindow == nil {
            cleanup()
        }
    }

    func cleanup() {
        activeTouchOrigins.removeAll()
        holdStartTime = nil
        stopTrackingTimer()
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        for touch in touches {
            activeTouchOrigins[ObjectIdentifier(touch)] = touch.location(in: self)
        }
        evaluateTouchState()
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard holdStartTime != nil else { return }
        for touch in touches {
            let key = ObjectIdentifier(touch)
            guard let origin = activeTouchOrigins[key] else { continue }
            let current = touch.location(in: self)
            let dist = hypot(current.x - origin.x, current.y - origin.y)
            if dist > maxMovementTolerance {
                // 手指发生拖动（擦屏/推气泡），立即作废本次判定
                invalidatedUntilAllLifted = true
                cancelHold()
                return
            }
        }
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        for touch in touches {
            activeTouchOrigins.removeValue(forKey: ObjectIdentifier(touch))
        }
        if activeTouchOrigins.isEmpty {
            invalidatedUntilAllLifted = false
        }
        evaluateTouchState()
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        for touch in touches {
            activeTouchOrigins.removeValue(forKey: ObjectIdentifier(touch))
        }
        if activeTouchOrigins.isEmpty {
            invalidatedUntilAllLifted = false
        }
        evaluateTouchState()
    }

    private func evaluateTouchState() {
        if activeTouchOrigins.count == 2 && !invalidatedUntilAllLifted {
            if holdStartTime == nil {
                startHold()
            }
        } else {
            cancelHold()
        }
    }

    private func startHold() {
        holdStartTime = CACurrentMediaTime()
        stopTrackingTimer()
        let link = CADisplayLink(target: self, selector: #selector(handleTick))
        link.add(to: .main, forMode: .common)
        displayLink = link
    }

    private func cancelHold() {
        holdStartTime = nil
        stopTrackingTimer()
        onProgressChanged?(0)
    }

    private func stopTrackingTimer() {
        displayLink?.invalidate()
        displayLink = nil
    }

    @objc private func handleTick() {
        guard let start = holdStartTime else {
            stopTrackingTimer()
            return
        }
        let elapsed = CACurrentMediaTime() - start
        let fraction = min(max(CGFloat(elapsed / max(holdDuration, 0.2)), 0), 1)
        onProgressChanged?(fraction)

        if fraction >= 1.0 {
            invalidatedUntilAllLifted = true
            holdStartTime = nil
            stopTrackingTimer()
            onProgressChanged?(0)

            let generator = UIImpactFeedbackGenerator(style: .medium)
            generator.impactOccurred()
            onExitTriggered?()
        }
    }
}
