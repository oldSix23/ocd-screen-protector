import SwiftUI

/// 贴后验收页（非锁屏）：自由切换「挡屏像素标尺」与「高亮纯白照气泡/白边」。
struct InspectModeView: View {
    @ObservedObject var prefs: PreferencesStore
    @ObservedObject var brightnessGuard: BrightnessGuard
    let geometry: ScreenGeometry
    let safeAreaTop: CGFloat
    let onClose: () -> Void

    enum Tab: String, CaseIterable, Identifiable {
        case ruler = "挡屏标尺"
        case pureWhite = "纯白照气泡"
        var id: String { rawValue }
    }

    @Environment(\.scenePhase) private var scenePhase
    @State private var selectedTab: Tab = .ruler
    @State private var showControls = true

    private var activeCornerRadiusOverride: CGFloat? {
        prefs.manualCornerRadiusOverride ? CGFloat(prefs.manualCornerRadiusPt) : nil
    }

    var body: some View {
        ZStack {
            // 主画面
            Group {
                switch selectedTab {
                case .ruler:
                    OcclusionRulerView(
                        geometry: geometry,
                        safeAreaTop: safeAreaTop,
                        cornerRadiusOverridePt: activeCornerRadiusOverride
                    )
                case .pureWhite:
                    Color.white
                        .ignoresSafeArea()
                }
            }
            .contentShape(Rectangle())
            .onTapGesture {
                withAnimation(.easeInOut(duration: 0.2)) {
                    showControls.toggle()
                }
            }

            // 底部极简悬浮胶囊（轻点屏幕可隐藏，方便无遮挡截图或检查底边）
            if showControls {
                VStack {
                    Spacer()

                    HStack(spacing: 8) {
                        ForEach(Tab.allCases) { tab in
                            Button {
                                selectedTab = tab
                            } label: {
                                Text(tab.rawValue)
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundStyle(selectedTab == tab ? .black : .white.opacity(0.85))
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 9)
                                    .background(
                                        selectedTab == tab ? Color.white : Color.clear,
                                        in: Capsule()
                                    )
                            }
                            .buttonStyle(.plain)
                        }

                        Divider()
                            .frame(height: 18)
                            .overlay(Color.white.opacity(0.22))

                        Button(action: closeInspect) {
                            Image(systemName: "xmark")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundStyle(.white.opacity(0.9))
                                .frame(width: 34, height: 34)
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(6)
                    .background(Color.black.opacity(0.78), in: Capsule())
                    .overlay(
                        Capsule()
                            .stroke(Color.white.opacity(0.18), lineWidth: 0.8)
                    )
                    .padding(.bottom, 34)
                }
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .ignoresSafeArea()
        .statusBarHidden(true)
        .persistentSystemOverlays(.hidden)
        .onAppear {
            brightnessGuard.activate(
                targetBrightness: selectedTab == .pureWhite ? 1.0 : (prefs.autoMaxBrightness ? 0.92 : nil),
                keepScreenAwake: true
            )
        }
        .onChange(of: selectedTab) { tab in
            brightnessGuard.activate(
                targetBrightness: tab == .pureWhite ? 1.0 : (prefs.autoMaxBrightness ? 0.92 : nil),
                keepScreenAwake: true
            )
        }
        .onDisappear {
            brightnessGuard.restore()
        }
        .onChange(of: scenePhase) { newPhase in
            if newPhase != .active {
                brightnessGuard.restore()
            } else {
                brightnessGuard.activate(
                    targetBrightness: selectedTab == .pureWhite ? 1.0 : (prefs.autoMaxBrightness ? 0.92 : nil),
                    keepScreenAwake: true
                )
            }
        }
    }

    private func closeInspect() {
        brightnessGuard.restore()
        onClose()
    }
}
