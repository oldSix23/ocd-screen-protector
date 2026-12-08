import SwiftUI

/// 贴后验收 & 开箱验屏页（非锁屏）：
/// 自由切换「挡屏像素标尺」「纯白照气泡」「查灰/RGB 坏点验屏」。
struct InspectModeView: View {
    @ObservedObject var prefs: PreferencesStore
    @ObservedObject var brightnessGuard: BrightnessGuard
    let geometry: ScreenGeometry
    let safeAreaTop: CGFloat
    let onClose: () -> Void

    enum Tab: String, CaseIterable, Identifiable {
        case ruler = "挡屏标尺"
        case pureWhite = "照气泡"
        case screenTest = "查灰验屏"
        var id: String { rawValue }
    }

    enum ScreenTestColor: String, CaseIterable, Identifiable {
        case black = "纯黑查灰"
        case red = "红"
        case green = "绿"
        case blue = "蓝"
        case gray = "灰阶"

        var id: String { rawValue }

        var color: Color {
            switch self {
            case .black: return .black
            case .red: return Color(red: 1.0, green: 0.0, blue: 0.0)
            case .green: return Color(red: 0.0, green: 1.0, blue: 0.0)
            case .blue: return Color(red: 0.0, green: 0.0, blue: 1.0)
            case .gray: return Color(white: 0.5)
            }
        }
    }

    @Environment(\.scenePhase) private var scenePhase
    @State private var selectedTab: Tab = .ruler
    @State private var selectedTestColor: ScreenTestColor = .black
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
                case .screenTest:
                    selectedTestColor.color
                        .ignoresSafeArea()
                }
            }
            .contentShape(Rectangle())
            .onTapGesture {
                withAnimation(.easeInOut(duration: 0.2)) {
                    showControls.toggle()
                }
            }

            // 底部极简悬浮控制区（轻点屏幕任意位置可隐藏，方便无遮挡截图或检查边缘）
            if showControls {
                VStack(spacing: 10) {
                    Spacer()

                    // 查灰验屏子色板（仅选「查灰验屏」时展示，支持查灰尘、坏点、偏色、抹布屏）
                    if selectedTab == .screenTest {
                        HStack(spacing: 8) {
                            ForEach(ScreenTestColor.allCases) { item in
                                Button {
                                    selectedTestColor = item
                                } label: {
                                    HStack(spacing: 5) {
                                        Circle()
                                            .fill(item.color)
                                            .frame(width: 11, height: 11)
                                            .overlay(
                                                Circle()
                                                    .stroke(Color.white.opacity(0.45), lineWidth: 0.8)
                                            )
                                        Text(item.rawValue)
                                            .font(.system(size: 11, weight: .semibold))
                                            .foregroundStyle(selectedTestColor == item ? .black : .white.opacity(0.88))
                                    }
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 6)
                                    .background(
                                        selectedTestColor == item ? Color.white : Color.black.opacity(0.75),
                                        in: Capsule()
                                    )
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(5)
                        .background(Color.black.opacity(0.70), in: Capsule())
                        .overlay(
                            Capsule()
                                .stroke(Color.white.opacity(0.16), lineWidth: 0.8)
                        )
                    }

                    HStack(spacing: 6) {
                        ForEach(Tab.allCases) { tab in
                            Button {
                                selectedTab = tab
                            } label: {
                                Text(tab.rawValue)
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundStyle(selectedTab == tab ? .black : .white.opacity(0.85))
                                    .padding(.horizontal, 13)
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
            updateBrightness()
        }
        .onChange(of: selectedTab) { _ in
            updateBrightness()
        }
        .onChange(of: selectedTestColor) { _ in
            updateBrightness()
        }
        .onDisappear {
            brightnessGuard.restore()
        }
        .onChange(of: scenePhase) { newPhase in
            if newPhase != .active {
                brightnessGuard.restore()
            } else {
                updateBrightness()
            }
        }
    }

    private func updateBrightness() {
        let target: CGFloat?
        switch selectedTab {
        case .pureWhite:
            target = 1.0
        case .ruler:
            target = prefs.autoMaxBrightness ? 0.92 : nil
        case .screenTest:
            target = selectedTestColor == .black ? nil : 0.95
        }
        brightnessGuard.activate(targetBrightness: target, keepScreenAwake: true)
    }

    private func closeInspect() {
        brightnessGuard.restore()
        onClose()
    }
}
