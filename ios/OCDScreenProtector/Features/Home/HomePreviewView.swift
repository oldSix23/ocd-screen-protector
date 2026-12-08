import SwiftUI
import UIKit

/// 首页：100% 真实全屏对位轮廓实时预览（所见即所得）+ 中央极简配置卡。
struct HomePreviewView: View {
    @ObservedObject var prefs: PreferencesStore
    let geometry: ScreenGeometry
    let safeAreaTop: CGFloat
    let onStartApplying: () -> Void
    let onOpenInspect: () -> Void

    @StateObject private var levelMotion = LevelMotionManager()
    @State private var showAdvancedSheet = false

    private var activeCornerRadiusOverride: CGFloat? {
        prefs.manualCornerRadiusOverride ? CGFloat(prefs.manualCornerRadiusPt) : nil
    }

    var body: some View {
        ZStack {
            // 1. 真实全屏对位轮廓背景（参数调整毫秒级实时反馈）
            OutlineCanvasView(
                geometry: geometry,
                safeAreaTop: safeAreaTop,
                lineColor: prefs.outlineColor.color,
                lineWidthPx: prefs.lineWidthPx,
                insetOffsetPx: prefs.insetOffsetPx,
                cornerRadiusOverridePt: activeCornerRadiusOverride,
                cutoutVerticalAdjustPt: CGFloat(prefs.cutoutVerticalAdjustPt),
                showOutline: true,
                showCenterAxis: prefs.showCenterAxis
            )

            // 2. 开启水平仪时，背景同步实时预览水平仪
            if prefs.showLevelOverlay && prefs.capabilities.supportsLevelOverlay {
                LevelOverlayView(motion: levelMotion)
                    .opacity(0.45)
            }

            // 3. 中央极简半透明控制卡（只放最直觉的高频项）
            VStack(spacing: 20) {
                VStack(spacing: 5) {
                    Text("强迫症贴膜")
                        .font(.system(size: 22, weight: .bold))
                        .foregroundStyle(.white)

                    Text("AA 区物理像素对位 · 屏内防误触")
                        .font(.system(size: 12))
                        .foregroundStyle(.white.opacity(0.58))
                }

                VStack(spacing: 14) {
                    // 线色选择
                    HStack {
                        Text("线条颜色")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(.white.opacity(0.88))

                        Spacer()

                        HStack(spacing: 10) {
                            ForEach(OutlineColorOption.allCases) { option in
                                Button {
                                    prefs.outlineColor = option
                                } label: {
                                    HStack(spacing: 5) {
                                        Circle()
                                            .fill(option.color)
                                            .frame(width: 11, height: 11)
                                        Text(option.label)
                                            .font(.system(size: 12, weight: .medium))
                                            .foregroundStyle(prefs.outlineColor == option ? .black : .white.opacity(0.82))
                                    }
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 6)
                                    .background(
                                        prefs.outlineColor == option
                                            ? Color.white
                                            : Color.white.opacity(0.10),
                                        in: Capsule()
                                    )
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }

                    // 线宽选择
                    HStack {
                        Text("线条粗细")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(.white.opacity(0.88))

                        Spacer()

                        HStack(spacing: 8) {
                            ForEach([1, 2, 3], id: \.self) { px in
                                Button {
                                    prefs.lineWidthPx = px
                                } label: {
                                    Text("\(px)px")
                                        .font(.system(size: 12, weight: .semibold, design: .monospaced))
                                        .foregroundStyle(prefs.lineWidthPx == px ? .black : .white.opacity(0.82))
                                        .frame(width: 46, height: 28)
                                        .background(
                                            prefs.lineWidthPx == px
                                                ? Color.white
                                                : Color.white.opacity(0.10),
                                            in: Capsule()
                                        )
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }

                    // 仅在硬件支持陀螺仪/运动传感器时展示十字水平仪开关
                    if prefs.capabilities.supportsLevelOverlay {
                        Toggle(isOn: $prefs.showLevelOverlay) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("十字水平仪")
                                    .font(.system(size: 14, weight: .medium))
                                    .foregroundStyle(.white.opacity(0.88))
                                Text("辅助手机桌面放平，贴 UV 膜更稳")
                                    .font(.system(size: 11))
                                    .foregroundStyle(.white.opacity(0.45))
                            }
                        }
                        .tint(Color(red: 0.13, green: 1.0, blue: 0.53))
                    }
                }

                // 主操作按钮
                VStack(spacing: 8) {
                    Button {
                        let generator = UIImpactFeedbackGenerator(style: .light)
                        generator.impactOccurred()
                        onStartApplying()
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "viewfinder")
                                .font(.system(size: 16, weight: .semibold))
                            Text("进入贴膜模式")
                                .font(.system(size: 16, weight: .semibold))
                        }
                        .foregroundStyle(.black)
                        .frame(maxWidth: .infinity)
                        .frame(height: 50)
                        .background(
                            Color(red: 0.13, green: 1.0, blue: 0.53),
                            in: RoundedRectangle(cornerRadius: 14, style: .continuous)
                        )
                        .contentShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }
                    .buttonStyle(.plain)
                    .contentShape(RoundedRectangle(cornerRadius: 14, style: .continuous))

                    Text("\(prefs.triggerMode.shortHint) · 双指长按退出")
                        .font(.system(size: 11))
                        .foregroundStyle(.white.opacity(0.5))
                        .multilineTextAlignment(.center)
                }

                Divider()
                    .overlay(Color.white.opacity(0.12))

                // 底部轻量二级入口
                HStack {
                    Button(action: onOpenInspect) {
                        Label("贴后验收", systemImage: "ruler")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(.white.opacity(0.86))
                    }
                    .buttonStyle(.plain)

                    Spacer()

                    Button {
                        showAdvancedSheet = true
                    } label: {
                        Label("更多设置", systemImage: "slider.horizontal.3")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(.white.opacity(0.70))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(22)
            .background(
                Color(white: 0.08).opacity(0.88),
                in: RoundedRectangle(cornerRadius: 24, style: .continuous)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .stroke(Color.white.opacity(0.14), lineWidth: 0.8)
            )
            .padding(.horizontal, 26)
        }
        .statusBarHidden(false)
        .onAppear {
            if prefs.showLevelOverlay {
                levelMotion.start()
            }
        }
        .onDisappear {
            levelMotion.stop()
        }
        .onChange(of: prefs.showLevelOverlay) { enabled in
            if enabled {
                levelMotion.start()
            } else {
                levelMotion.stop()
            }
        }
        .sheet(isPresented: $showAdvancedSheet) {
            AdvancedSettingsSheet(
                prefs: prefs,
                geometry: geometry,
                safeAreaTop: safeAreaTop
            )
            .presentationDetents([.medium, .large])
            .presentationDragIndicator(.visible)
        }
    }
}
