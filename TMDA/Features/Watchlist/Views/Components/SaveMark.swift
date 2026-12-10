import SwiftUI

struct SaveMark: View {
    let saved: Bool

    // The prism's translucent center is designed for long borders.
    private let colors = LinearGradient(
        colors: [Theater.brightCyan, Theater.hotPink],
        startPoint: .topLeading, endPoint: .bottomTrailing
    )

    var body: some View {
        if saved {
            Ribbon().fill(colors)
                .overlay {
                    Image(systemName: "checkmark")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(Theater.background)
                        .offset(y: -3)
                }
        } else {
            Ribbon().stroke(
                colors,
                style: StrokeStyle(lineWidth: 1.8, lineCap: .round, lineJoin: .round)
            )
        }
    }

    private struct Ribbon: Shape {
        func path(in rect: CGRect) -> Path {
            let width = rect.width
            let height = rect.height
            let left = 0.17 * width
            let right = 0.83 * width
            let top = 0.09 * height
            let corner = 0.18 * width

            var path = Path()
            path.move(to: CGPoint(x: left, y: 0.88 * height))
            path.addLine(to: CGPoint(x: left, y: top + corner))
            path.addQuadCurve(
                to: CGPoint(x: left + corner, y: top),
                control: CGPoint(x: left, y: top)
            )
            path.addLine(to: CGPoint(x: right - corner, y: top))
            path.addQuadCurve(
                to: CGPoint(x: right, y: top + corner),
                control: CGPoint(x: right, y: top)
            )
            path.addLine(to: CGPoint(x: right, y: 0.88 * height))
            path.addLine(to: CGPoint(x: 0.5 * width, y: 0.67 * height))
            path.closeSubpath()
            return path
        }
    }
}
