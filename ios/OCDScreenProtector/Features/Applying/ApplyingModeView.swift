import SwiftUI

/// 贴膜锁屏态：
/// - 默认直接进入「对位轮廓」（99% 纯黑底可直接清灰 + 对位一屏完成，零操作门槛）；
/// - 免触控触发（默认按任意音量键）可一键临时隐去线条与水平仪，变 100% 纯黑查边角微尘；
/// - 屏内全屏防误触吞掉一切单指点击与擦拭滑动；双指静止长按 1 秒（或连按 3 次音量键）退出。
struct ApplyingModeView: View {
    @ObservedObject var prefs: PreferencesStore
    @ObservedObject var brightnessGuard: BrightnessGuard
    let geometry: ScreenGeometry
    let safeAreaTop: CGFloat
    let onExit: () -> Void

    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var triggerHub = TriggerHub()
    @StateObject private var levelMotion = LevelMotionManager()

    @State private var showOutline = true
    @State private var showEntryToast = true
    @State private var isEdgeDeferActive = false
    @State private var toastHideTask: DispatchWorkItem?
    @State private var triggerStartTask: DispatchWorkItem?

    private var activeCornerRadiusOverride: CGFloat? {
        prefs.manualCornerRadiusOverride ? CGFloat(prefs.manualCornerRadiusPt) : nil
    }

    var body: some View {
        ZStack {
            // 1. 纯黑 / 对位轮廓画布
            OutlineCanvasView(
                geometry: geometry,
                safeAreaTop: safeAreaTop,
                lineColor: prefs.outlineColor.color,
                lineWidthPx: prefs.lineWidthPx,
                insetOffsetPx: prefs.insetOffsetPx,
                cornerRadiusOverridePt: activeCornerRadiusOverride,
                cutoutVerticalAdjustPt: CGFloat(prefs.cutoutVerticalAdjustPt),
                showOutline: showOutline,
                showCenterAxis: prefs.showCenterAxis
            )

            // 2. 十字水平仪（仅在显示轮廓态且用户开启时呈现，切纯黑查灰时一并隐去）
            if showOutline && prefs.showLevelOverlay && prefs.capabilities.supportsLevelOverlay {
                LevelOverlayView(motion: levelMotion)
            }

            // 3. 首次进入 2.2 秒极简操作提示（自动淡出，不拦截触控）
            if showEntryToast {
                VStack(spacing: 6) {
                    Text(prefs.triggerMode.shortHint)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.92))

                    Text(exitHintText)
                        .font(.system(size: 12))
                        .foregroundStyle(.white.opacity(0.62))
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 12)
                .background(Color.black.opacity(0.76), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .stroke(Color.white.opacity(0.14), lineWidth: 0.8)
                )
                .transition(.opacity)
                .allowsHitTesting(false)
            }

            // 3.5 若用户选了语音口令但未授麦克风/语音权限，给出极简温和提示
            if prefs.triggerMode == .offlineVoice && triggerHub.voiceStatus == .permissionDenied {
                VStack {
                    Text("请在系统设置中允许麦克风与语音识别权限以启用口令")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(.white.opacity(0.9))
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                        .background(Color.red.opacity(0.75), in: Capsule())
                        .padding(.top, safeAreaTop + 14)
                    Spacer()
                }
                .allowsHitTesting(false)
            }

            // 4. 全屏防误触吞噬层 + 双指静止长按 1 秒退出判定
            TwoFingerHoldExitOverlay(holdDuration: 1.0, onExit: performExit)
        }
        .ignoresSafeArea()
        .statusBarHidden(true)
        .persistentSystemOverlays(.hidden)
        .defersSystemGestures(on: isEdgeDeferActive ? .all : [])
        .onAppear {
            startApplyingSession()
            scheduleEntryToastFade()
        }
        .onDisappear {
            stopApplyingSession()
        }
        .onChange(of: scenePhase) { newPhase in
            if newPhase == .active {
                startApplyingSession()
            } else {
                // 切后台或失活立即还原系统原亮度与音量，绝不残留高亮状态
                stopApplyingSession()
            }
        }
    }

    private var exitHintText: String {
        switch prefs.triggerMode {
        case .volumeKey:
            return "双指静止长按 1 秒退出 · 或连按 3 次音量键"
        case .offlineVoice:
            return "双指静止长按 1 秒退出 · 或说「退出」"
        case .deskTap, .none:
            return "双指静止长按 1 秒退出"
        }
    }

    private func startApplyingSession() {
        brightnessGuard.activate(
            targetBrightness: prefs.autoMaxBrightness ? 0.92 : nil,
            keepScreenAwake: true
        )
        if prefs.showLevelOverlay && prefs.capabilities.supportsLevelOverlay {
            levelMotion.start()
        }

        // 等 fullScreenCover 转场落稳后再激活边缘双滑防误触与音量监听，避免与系统转场冲突
        triggerStartTask?.cancel()
        let task = DispatchWorkItem {
            isEdgeDeferActive = true
            triggerHub.start(
                mode: prefs.triggerMode,
                onToggleOutline: {
                    showOutline.toggle()
                },
                onExit: {
                    performExit()
                }
            )
        }
        triggerStartTask = task
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.22, execute: task)
    }

    private func stopApplyingSession() {
        toastHideTask?.cancel()
        toastHideTask = nil
        triggerStartTask?.cancel()
        triggerStartTask = nil
        isEdgeDeferActive = false
        triggerHub.stop()
        levelMotion.stop()
        brightnessGuard.restore()
    }

    private func performExit() {
        stopApplyingSession()
        onExit()
    }

    private func scheduleEntryToastFade() {
        toastHideTask?.cancel()
        showEntryToast = true
        let task = DispatchWorkItem {
            withAnimation(.easeOut(duration: 0.35)) {
                showEntryToast = false
            }
        }
        toastHideTask = task
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.2, execute: task)
    }
}
