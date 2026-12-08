import SwiftUI

/// 折叠式高级设置抽屉：严格按 `DeviceCapabilities` 裁剪，绝不展示当前设备/渠道不可用的选项。
struct AdvancedSettingsSheet: View {
    @ObservedObject var prefs: PreferencesStore
    let geometry: ScreenGeometry
    let safeAreaTop: CGFloat

    @Environment(\.dismiss) private var dismiss
    @State private var showGuidedAccessGuide = false
    @State private var showActionButtonGuide = false

    private var hasDynamicIsland: Bool {
        if case .dynamicIsland = geometry.cutoutStyle(safeAreaTop: safeAreaTop) {
            return true
        }
        return false
    }

    var body: some View {
        NavigationStack {
            List {
                // 1. 屏幕辅助与防误触
                Section {
                    Toggle("贴膜时自动拉高亮度", isOn: $prefs.autoMaxBrightness)

                    Toggle(isOn: $prefs.showCenterAxis) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("中心对齐十字虚线")
                            Text("适合无黑边全透明膜、水凝软膜居中对齐")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }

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
                    Text("辅助线与防误触")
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

                        // 仅在配备实体「操作按钮」的机型上展示绑定指南
                        if prefs.capabilities.supportsActionButton {
                            Button {
                                showActionButtonGuide = true
                            } label: {
                                HStack {
                                    VStack(alignment: .leading, spacing: 3) {
                                        Text("操作按钮（Action Button）联动")
                                            .foregroundStyle(.primary)
                                        Text("通过官方快捷指令绑定侧边操作按钮，免碰屏瞬切")
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                    Spacer()
                                    Image(systemName: "chevron.right")
                                        .font(.caption)
                                        .foregroundStyle(.tertiary)
                                }
                            }
                        }
                    } header: {
                        Text("免碰屏幕显隐线条")
                    } footer: {
                        triggerFooterText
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
                        Text("v1.1.0 · \(prefs.capabilities.channel.displayName)")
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
            .sheet(isPresented: $showActionButtonGuide) {
                ActionButtonGuideSheet()
            }
        }
    }

    @ViewBuilder
    private var triggerFooterText: some View {
        switch prefs.triggerMode {
        case .volumeKey:
            Text("贴膜模式下按任意音量键秒切纯黑/轮廓（自动锚定当前音量不跳变）；1.2 秒内连按 3 次音量键可直接退出。")
        case .deskTap:
            Text("手机平放桌面时，轻敲手机旁桌面或金属中框两下即可显隐轮廓线（零权限）。")
        case .offlineVoice:
            Text("仅进入贴膜模式后在设备端离线识别中文口令：说「切换 / 黑屏 / 轮廓」显隐线条，说「退出」返回首页（全程不上传音频）。")
        case .none:
            Text("保持极简一屏贴膜，全程不响应额外切换动作。")
        }
    }
}
