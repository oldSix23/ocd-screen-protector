import SwiftUI
import UIKit

/// iOS 原生「引导式访问（Guided Access）」3 步极简图文贴士：
/// 为重度强迫症提供 100% 物理级封死底部小白条与边缘手势的方法。
struct GuidedAccessGuideSheet: View {
    let showVolumeTip: Bool
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    Text("常规防误触已屏蔽屏内单指操作并开启边缘双滑保护；如果担心湿巾用力反复擦拭底边仍触发回桌面，可以借用 iOS 自带的「引导式访问」彻底锁死屏幕。")
                        .font(.system(size: 14))
                        .foregroundStyle(.secondary)
                        .lineSpacing(4)

                    stepRow(
                        number: "1",
                        title: "首次打开系统总开关（仅需一次）",
                        detail: "前往「设置 → 辅助功能 → 引导式访问」，打开「引导式访问」及「辅助功能快捷键」。"
                    )

                    stepRow(
                        number: "2",
                        title: "在贴膜页连按 3 下侧边电源键",
                        detail: "进入本 App 的贴膜模式后，快速连按 3 下右侧电源键并点「开始」，底部小白条与下滑通知栏将被原地彻底锁死。"
                    )

                    stepRow(
                        number: "3",
                        title: "贴完后再连按 3 下电源键退出",
                        detail: "验证面容 ID 或密码即可立刻解开系统锁定，恢复正常使用。"
                    )

                    if showVolumeTip {
                        HStack(alignment: .top, spacing: 10) {
                            Image(systemName: "speaker.wave.2.fill")
                                .foregroundStyle(Color(red: 0.13, green: 1.0, blue: 0.53))
                                .padding(.top, 2)
                            Text("提示：开启引导式访问前点一下左下角「选项」，请保持「音量按钮」处于开启状态，这样锁定后依然能按音量键秒切纯黑查灰。")
                                .font(.system(size: 13))
                                .foregroundStyle(.primary)
                                .lineSpacing(3)
                        }
                        .padding(14)
                        .background(
                            Color(red: 0.13, green: 1.0, blue: 0.53).opacity(0.12),
                            in: RoundedRectangle(cornerRadius: 14, style: .continuous)
                        )
                    }

                    Button {
                        if let url = URL(string: UIApplication.openSettingsURLString) {
                            UIApplication.shared.open(url)
                        }
                    } label: {
                        Text("打开系统设置")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(.black)
                            .frame(maxWidth: .infinity)
                            .frame(height: 46)
                            .background(Color.white, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }
                    .padding(.top, 6)
                }
                .padding(20)
            }
            .navigationTitle("强力防误触指南")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("关闭") { dismiss() }
                }
            }
        }
    }

    private func stepRow(number: String, title: String, detail: String) -> some View {
        HStack(alignment: .top, spacing: 14) {
            Text(number)
                .font(.system(size: 14, weight: .bold, design: .monospaced))
                .foregroundStyle(.black)
                .frame(width: 26, height: 26)
                .background(Color.white, in: Circle())

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.system(size: 15, weight: .semibold))
                Text(detail)
                    .font(.system(size: 13))
                    .foregroundStyle(.secondary)
                    .lineSpacing(3)
            }
        }
    }
}
