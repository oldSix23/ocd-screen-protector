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

private enum ActiveModal: String, Identifiable {
    case applying
    case inspect

    var id: String { rawValue }
}

private struct RootContainerView: View {
    @ObservedObject var prefs: PreferencesStore
    @ObservedObject var brightnessGuard: BrightnessGuard

    @Environment(\.displayScale) private var displayScale
    @State private var activeModal: ActiveModal?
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

        HomePreviewView(
            prefs: prefs,
            geometry: geometry,
            safeAreaTop: safeTop,
            onStartApplying: {
                activeModal = .applying
            },
            onOpenInspect: {
                activeModal = .inspect
            }
        )
        .background(
            // 仅作安全区高度探测，不包裹交互层，避免影响按钮点击命中区
            GeometryReader { proxy in
                Color.black
                    .onAppear {
                        recordSafeAreaTop(proxy.safeAreaInsets.top, geometry: geometry)
                    }
                    .onChange(of: proxy.safeAreaInsets.top) { newTop in
                        recordSafeAreaTop(newTop, geometry: geometry)
                    }
            }
            .allowsHitTesting(false)
        )
        .fullScreenCover(item: $activeModal) { modal in
            switch modal {
            case .applying:
                ApplyingModeView(
                    prefs: prefs,
                    brightnessGuard: brightnessGuard,
                    geometry: geometry,
                    safeAreaTop: safeTop,
                    onExit: {
                        activeModal = nil
                    }
                )
            case .inspect:
                InspectModeView(
                    prefs: prefs,
                    brightnessGuard: brightnessGuard,
                    geometry: geometry,
                    safeAreaTop: safeTop,
                    onClose: {
                        activeModal = nil
                    }
                )
            }
        }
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
