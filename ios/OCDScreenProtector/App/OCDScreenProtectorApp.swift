import SwiftUI

@main
struct OCDScreenProtectorApp: App {
    @StateObject private var prefs = PreferencesStore()
    @StateObject private var brightnessGuard = BrightnessGuard()

    var body: some Scene {
        WindowGroup {
            RootContainerView(
                prefs: prefs,
                brightnessGuard: brightnessGuard
            )
            .preferredColorScheme(.dark)
        }
    }
}

private enum AppScreen {
    case home
    case applying
    case inspect
}

private struct RootContainerView: View {
    @ObservedObject var prefs: PreferencesStore
    @ObservedObject var brightnessGuard: BrightnessGuard

    @Environment(\.displayScale) private var displayScale
    @State private var screen: AppScreen = .home
    @State private var lockedSafeAreaTop: CGFloat = 0

    var body: some View {
        let safeTop = max(
            lockedSafeAreaTop,
            ScreenGeometry.currentWindowSafeAreaTop(fallback: 0)
        )
        let geometry = ScreenGeometry.resolve(
            safeAreaTop: safeTop,
            displayScale: displayScale
        )

        ZStack {
            // 非忽略安全区的隐形探测层：首帧可靠捕获顶部安全区高度（不裁剪主界面）
            GeometryReader { proxy in
                Color.clear
                    .onAppear {
                        recordSafeAreaTop(proxy.safeAreaInsets.top, geometry: geometry)
                    }
                    .onChange(of: proxy.safeAreaInsets.top) { newTop in
                        recordSafeAreaTop(newTop, geometry: geometry)
                    }
            }
            .allowsHitTesting(false)

            // 全屏主界面层：真正 100% 铺满物理屏幕每一像素
            Group {
                switch screen {
                case .home:
                    HomePreviewView(
                        prefs: prefs,
                        geometry: geometry,
                        safeAreaTop: safeTop,
                        onStartApplying: {
                            withAnimation(.easeInOut(duration: 0.18)) {
                                screen = .applying
                            }
                        },
                        onOpenInspect: {
                            withAnimation(.easeInOut(duration: 0.18)) {
                                screen = .inspect
                            }
                        }
                    )

                case .applying:
                    ApplyingModeView(
                        prefs: prefs,
                        brightnessGuard: brightnessGuard,
                        geometry: geometry,
                        safeAreaTop: safeTop,
                        onExit: {
                            withAnimation(.easeInOut(duration: 0.18)) {
                                screen = .home
                            }
                        }
                    )

                case .inspect:
                    InspectModeView(
                        prefs: prefs,
                        brightnessGuard: brightnessGuard,
                        geometry: geometry,
                        safeAreaTop: safeTop,
                        onClose: {
                            withAnimation(.easeInOut(duration: 0.18)) {
                                screen = .home
                            }
                        }
                    )
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .ignoresSafeArea()
        }
        .background(Color.black.ignoresSafeArea())
    }

    private func recordSafeAreaTop(_ measured: CGFloat, geometry: ScreenGeometry) {
        let resolved = ScreenGeometry.currentWindowSafeAreaTop(fallback: measured)
        if resolved > lockedSafeAreaTop {
            lockedSafeAreaTop = resolved
        }
        if !prefs.manualCornerRadiusOverride {
            prefs.manualCornerRadiusPt = Double(geometry.screenCornerRadius)
        }
    }
}
