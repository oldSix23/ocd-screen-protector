import SwiftUI

/// 折叠式高级设置抽屉：严格按 `DeviceCapabilities` 裁剪，绝不展示当前设备/渠道不可用的选项。
struct AdvancedSettingsSheet: View {
    @ObservedObject var prefs: PreferencesStore
    let geometry: ScreenGeometry
    let safeAreaTop: CGFloat

    @Environment(\.dismiss) private var dismiss
    @State private var showGuidedAccessGuide = false

    private var hasDynamicIsland: Bool {
        if case .dynamicIsland = geometry.cutoutStyle(safeAreaTop: safeAreaTop) {
            return true
        }
        return false
    }

    var body: some View {
        NavigationStack {
            List {
                // 1. 屏幕与防误触
                Section {
                    Toggle("贴膜时自动拉高亮度", isOn: $prefs.autoMaxBrightness)

                    Button {
                        showGuidedAccessGuide = true
                    } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 3) {
                                Text("防抹布误滑回桌面（强力锁屏）")
                                    .foregroundStyle(.primary)
                                Text("使用 iOS 原生「引导式访问」彻底锁死边缘手势")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.caption)
                                .foregroundStyle(.tertiary)
                        }
                    }
                } header: {
                    Text("防误触与显示")
                }

                // 2. 免触控切换方式（仅展示当前构建变体与硬件合法可用的项）
                if prefs.capabilities.availableTriggerModes.count > 1 {
                    Section {
                        Picker("纯黑查灰切换方式", selection: $prefs.triggerMode) {
                            ForEach(prefs.capabilities.availableTriggerModes) { mode in
                                Text(mode.title).tag(mode)
                            }
                        }
                        .pickerStyle(.inline)
                        .labelsHidden()
                    } header: {
                        Text("免碰屏幕显隐线条")
                    } footer: {
                        if prefs.triggerMode == .volumeKey {
                            Text("贴膜模式下按任意音量键秒切纯黑/轮廓；1.2 秒内连按 3 次音量键可直接退出。退出时自动恢复原音量。")
                        } else if prefs.triggerMode == .deskTap {
                            Text("手机平放桌面时，轻敲手机旁桌面或金属中框两下即可显隐轮廓线（零权限）。")
                        } else {
                            Text("保持极简一屏贴膜，全程不响应额外切换动作。")
                        }
                    }
                }

                // 3. 极客屏幕微调（默认不需要碰）
                Section {
                    Stepper(value: $prefs.insetOffsetPx, in: 0...6) {
                        HStack {
                            Text("轮廓整体微内缩")
                            Spacer()
                            Text("\(prefs.insetOffsetPx) px")
                                .font(.system(.body, design: .monospaced))
                                .foregroundStyle(.secondary)
                        }
                    }

                    if hasDynamicIsland {
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Text("灵动岛纵向微调")
                                Spacer()
                                Text(String(format: "%+.1f pt", prefs.cutoutVerticalAdjustPt))
                                    .font(.system(.caption, design: .monospaced))
                                    .foregroundStyle(.secondary)
                            }
                            Slider(value: $prefs.cutoutVerticalAdjustPt, in: -4...4, step: 0.5)
                        }
                    }

                    Toggle("手动覆盖 R 角曲率", isOn: $prefs.manualCornerRadiusOverride)

                    if prefs.manualCornerRadiusOverride {
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Text("圆角半径")
                                Spacer()
                                Text(String(format: "%.1f pt", prefs.manualCornerRadiusPt))
                                    .font(.system(.caption, design: .monospaced))
                                    .foregroundStyle(.secondary)
                            }
                            Slider(value: $prefs.manualCornerRadiusPt, in: 0...72, step: 0.5)
                        }
                    }

                    Button("恢复自动校准参数", role: .destructive) {
                        prefs.resetAdvancedCalibration(defaultCornerRadius: geometry.screenCornerRadius)
                    }
                } header: {
                    Text("极客屏幕微调（一般无需修改）")
                } footer: {
                    Text(
                        String(
                            format: "当前识别：%@ · 圆角 %.1f pt（%@）· %d PPI",
                            geometry.machineId,
                            geometry.screenCornerRadius,
                            prefs.capabilities.hasHardwareCornerRadiusAPI ? "系统直读" : "机型表",
                            Int(geometry.ppi)
                        )
                    )
                }

                // 4. 构建信息
                Section {
                    HStack {
                        Text("当前版本")
                        Spacer()
                        Text("v1.0.0 · \(prefs.capabilities.channel.displayName)")
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .navigationTitle("更多设置")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("完成") {
                        dismiss()
                    }
                }
            }
            .sheet(isPresented: $showGuidedAccessGuide) {
                GuidedAccessGuideSheet(showVolumeTip: prefs.capabilities.supportsVolumeKeyTrigger)
            }
        }
    }
}
