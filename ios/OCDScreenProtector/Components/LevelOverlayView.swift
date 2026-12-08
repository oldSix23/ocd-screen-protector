import SwiftUI

/// 居中高精度十字水平仪浮层：适配 UV 胶水膜或需要桌面绝对放平的贴膜场景。
struct LevelOverlayView: View {
    @ObservedObject var motion: LevelMotionManager

    private let ringDiameter: CGFloat = 116
    private let maxOffset: CGFloat = 40

    var body: some View {
        let accent: Color = motion.isLevel
            ? Color(red: 0.13, green: 1.0, blue: 0.53)
            : Color.white.opacity(0.62)

        let offsetX = CGFloat(max(-1, min(1, motion.rollDegrees / 15.0))) * maxOffset
        let offsetY = CGFloat(max(-1, min(1, motion.pitchDegrees / 15.0))) * maxOffset
        let totalTilt = hypot(motion.rollDegrees, motion.pitchDegrees)

        VStack(spacing: 12) {
            ZStack {
                // 外环与目标中心小环
                Circle()
                    .stroke(accent.opacity(0.45), lineWidth: 1)
                    .frame(width: ringDiameter, height: ringDiameter)

                Circle()
                    .stroke(accent.opacity(0.85), lineWidth: 1.2)
                    .frame(width: 18, height: 18)

                // 固定十字准星
                Rectangle()
                    .fill(accent.opacity(0.35))
                    .frame(width: ringDiameter + 24, height: 1)

                Rectangle()
                    .fill(accent.opacity(0.35))
                    .frame(width: 1, height: ringDiameter + 24)

                // 实时气泡准点
                Circle()
                    .fill(accent)
                    .frame(width: 12, height: 12)
                    .offset(x: offsetX, y: offsetY)
                    .animation(.linear(duration: 0.05), value: offsetX)
                    .animation(.linear(duration: 0.05), value: offsetY)
            }

            Text(motion.isLevel ? "已水平 · 0.0°" : String(format: "%.1f°", totalTilt))
                .font(.system(size: 12, weight: .medium, design: .monospaced))
                .foregroundStyle(accent)
                .padding(.horizontal, 10)
                .padding(.vertical, 4)
                .background(Color.black.opacity(0.55), in: Capsule())
        }
        .allowsHitTesting(false)
    }
}
