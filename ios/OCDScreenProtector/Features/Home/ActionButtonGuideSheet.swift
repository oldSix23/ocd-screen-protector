import SwiftUI
import UIKit

/// 支持实体「操作按钮（Action Button）」的 iPhone 专属 3 步绑定指南。
struct ActionButtonGuideSheet: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    Text("本应用已内置苹果官方 App Intents 快捷指令，可直接绑定到机身左侧实体「操作按钮」，无需修改系统音量即可在贴膜时一键免触碰显隐轮廓线（100% 合规，上架版同样支持）。")
                        .font(.system(size: 14))
                        .foregroundStyle(.secondary)
                        .lineSpacing(4)

                    stepRow(
                        number: "1",
                        title: "打开系统「操作按钮」设置",
                        detail: "前往「设置 → 操作按钮」，左右滑动选择「快捷指令」。"
                    )

                    stepRow(
                        number: "2",
                        title: "选中本应用的「显隐贴膜轮廓线」",
                        detail: "点击「选取快捷指令」，在应用列表中找到「强迫症贴膜」，选中「显隐贴膜轮廓线」。"
                    )

                    stepRow(
                        number: "3",
                        title: "贴膜时按一下即可瞬切纯黑/轮廓",
                        detail: "进入贴膜模式后，按住操作按钮即可在「对位轮廓」与「100% 纯黑查灰」之间无闪屏秒切，与音量键、语音或敲桌面互不冲突。"
                    )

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
            .navigationTitle("操作按钮快捷联动")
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
