import SwiftUI

/// 贴后验收：物理像素级挡屏标尺（1 / 2 / 4 / 6 / 8 px 分层参考线 + 实时 PPI 换算毫米）。
struct OcclusionRulerView: View {
    let geometry: ScreenGeometry
    let safeAreaTop: CGFloat
    let cornerRadiusOverridePt: CGFloat?

    private struct RulerBand: Identifiable {
        let px: Int
        let color: Color
        var id: Int { px }
    }

    private let bands: [RulerBand] = [
        RulerBand(px: 1, color: Color(red: 0.13, green: 1.0, blue: 0.53)),   // 最外圈 1px 绿线（看得见即零挡屏）
        RulerBand(px: 2, color: Color(red: 0.22, green: 0.74, blue: 0.97)),   // 2px 蓝线
        RulerBand(px: 4, color: Color(red: 0.98, green: 0.75, blue: 0.14)),   // 4px 黄线
        RulerBand(px: 6, color: Color(red: 0.98, green: 0.57, blue: 0.24)),   // 6px 橙线
        RulerBand(px: 8, color: Color(red: 0.97, green: 0.44, blue: 0.44))    // 8px 红线
    ]

    var body: some View {
        let onePxPt = geometry.points(forPhysicalPixels: 1)
        let baseRadius = cornerRadiusOverridePt ?? geometry.screenCornerRadius

        ZStack {
            Color.black.ignoresSafeArea()

            // 在屏幕物理边缘向内 0, 2, 4, 6, 8 像素处绘制 1px 极细同心参考线
            ForEach(bands) { band in
                let insetPx = CGFloat(band.px == 1 ? 0 : band.px)
                let insetPt = geometry.points(forPhysicalPixels: insetPx)
                let radius = max(0, baseRadius - insetPt)

                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .strokeBorder(band.color, lineWidth: onePxPt)
                    .padding(insetPt)
                    .ignoresSafeArea()
            }

            // 中央实测读数对照卡
            VStack(spacing: 14) {
                VStack(spacing: 4) {
                    Text("贴后挡屏验收标尺")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(.white)

                    Text(resolutionSummary)
                        .font(.system(size: 12, design: .monospaced))
                        .foregroundStyle(.white.opacity(0.55))
                }

                VStack(spacing: 8) {
                    ForEach(bands) { band in
                        let mm = geometry.millimeters(forPhysicalPixels: CGFloat(band.px))
                        HStack(spacing: 12) {
                            RoundedRectangle(cornerRadius: 2)
                                .fill(band.color)
                                .frame(width: 24, height: 3)

                            Text("\(band.px) px")
                                .font(.system(size: 14, weight: .semibold, design: .monospaced))
                                .foregroundStyle(.white)
                                .frame(width: 46, alignment: .leading)

                            Text(String(format: "≈ %.2f mm", mm))
                                .font(.system(size: 14, design: .monospaced))
                                .foregroundStyle(.white.opacity(0.8))

                            Spacer()

                            if band.px == 1 {
                                Text("可见 = 零挡屏")
                                    .font(.system(size: 11, weight: .medium))
                                    .foregroundStyle(band.color)
                            }
                        }
                    }
                }
                .padding(16)
                .background(Color.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .stroke(Color.white.opacity(0.12), lineWidth: 0.8)
                )

                Text("观察四边最外圈 1px 绿线是否完整可见；若被黑边遮挡，\n可对照最外可见色线读出大致挡屏像素与毫米值。")
                    .font(.system(size: 12))
                    .foregroundStyle(.white.opacity(0.55))
                    .multilineTextAlignment(.center)
                    .lineSpacing(4)
            }
            .padding(.horizontal, 28)
        }
        .ignoresSafeArea()
    }

    private var resolutionSummary: String {
        let bounds = UIScreen.main.nativeBounds
        let w = Int(bounds.width.rounded())
        let h = Int(bounds.height.rounded())
        return "\(w) × \(h) px  ·  \(Int(geometry.ppi)) PPI"
    }
}
