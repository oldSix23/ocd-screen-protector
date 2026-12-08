import SwiftUI

/// 真·物理像素级对位轮廓画布：
/// 纯黑 OLED 底 + 紧贴屏幕 AA 区最外圈的连续曲率（Squircle）轮廓线 + 灵动岛/刘海轮廓 + 可选中心对齐十字虚线。
struct OutlineCanvasView: View {
    let geometry: ScreenGeometry
    let safeAreaTop: CGFloat
    let lineColor: Color
    let lineWidthPx: Int
    let insetOffsetPx: Int
    let cornerRadiusOverridePt: CGFloat?
    let cutoutVerticalAdjustPt: CGFloat
    let showOutline: Bool
    var showCenterAxis: Bool = false

    var body: some View {
        ZStack(alignment: .top) {
            Color.black
                .ignoresSafeArea()

            if showOutline {
                let lineWidthPt = geometry.points(forPhysicalPixels: CGFloat(lineWidthPx))
                let insetPt = geometry.points(forPhysicalPixels: CGFloat(insetOffsetPx))
                let baseRadius = cornerRadiusOverridePt ?? geometry.screenCornerRadius
                let concentricRadius = max(0, baseRadius - insetPt)

                // 外圈贴边连续曲率轮廓（strokeBorder 严格向内描边，避免任何亚像素裁切）
                RoundedRectangle(cornerRadius: concentricRadius, style: .continuous)
                    .strokeBorder(lineColor, lineWidth: lineWidthPt)
                    .padding(insetPt)
                    .ignoresSafeArea()

                // 可选中心对齐十字虚线（专门辅助无黑边全透明膜 / 水凝膜居正对位，切纯黑查灰时自动隐去）
                if showCenterAxis {
                    CenterAxisLinesShape()
                        .stroke(
                            lineColor.opacity(0.32),
                            style: StrokeStyle(
                                lineWidth: geometry.points(forPhysicalPixels: 1),
                                dash: [6, 6]
                            )
                        )
                        .ignoresSafeArea()
                }

                // 顶部挖孔（灵动岛 / 刘海）外轮廓锚点
                cutoutOverlay(lineWidthPt: lineWidthPt)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .ignoresSafeArea()
        .allowsHitTesting(false)
    }

    @ViewBuilder
    private func cutoutOverlay(lineWidthPt: CGFloat) -> some View {
        switch geometry.cutoutStyle(
            safeAreaTop: safeAreaTop,
            verticalAdjustPt: cutoutVerticalAdjustPt
        ) {
        case .none:
            EmptyView()

        case let .dynamicIsland(width, height, topOffset):
            let expandPt = lineWidthPt
            Capsule(style: .continuous)
                .stroke(lineColor, lineWidth: lineWidthPt)
                .frame(width: width + expandPt * 2, height: height + expandPt * 2)
                .padding(.top, max(0, topOffset - expandPt))
                .ignoresSafeArea()

        case let .notch(width, height):
            NotchBottomOutlineShape(cornerRadius: 18)
                .stroke(lineColor, style: StrokeStyle(lineWidth: lineWidthPt, lineCap: .round, lineJoin: .round))
                .frame(width: width, height: height)
                .ignoresSafeArea()
        }
    }
}

private struct CenterAxisLinesShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        // 竖向中轴线
        path.move(to: CGPoint(x: rect.midX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.midX, y: rect.maxY))
        // 横向中轴线
        path.move(to: CGPoint(x: rect.minX, y: rect.midY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.midY))
        return path
    }
}

/// 传统刘海屏的 U 形外轮廓路径（仅描左右与底边，顶部自然与屏幕外框汇合）。
private struct NotchBottomOutlineShape: Shape {
    let cornerRadius: CGFloat

    func path(in rect: CGRect) -> Path {
        let r = min(cornerRadius, rect.height, rect.width / 2)
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY - r))
        path.addQuadCurve(
            to: CGPoint(x: rect.minX + r, y: rect.maxY),
            control: CGPoint(x: rect.minX, y: rect.maxY)
        )
        path.addLine(to: CGPoint(x: rect.maxX - r, y: rect.maxY))
        path.addQuadCurve(
            to: CGPoint(x: rect.maxX, y: rect.maxY - r),
            control: CGPoint(x: rect.maxX, y: rect.maxY)
        )
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        return path
    }
}
