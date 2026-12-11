import SwiftUI

struct PosterBezel: Shape {
    func path(in rect: CGRect) -> Path {
        let lean = min(13, rect.width * 0.085)
        let leading = rect.minX
        let trailing = rect.maxX
        let top = rect.minY
        let bottom = rect.maxY
        let radius = min(15, rect.width * 0.12)

        let points = [
            CGPoint(x: leading + lean, y: top),
            CGPoint(x: trailing, y: top),
            CGPoint(x: trailing - lean, y: bottom),
            CGPoint(x: leading, y: bottom)
        ]
        var outline = Path()
        outline.move(to: CGPoint(x: rect.midX, y: top))
        outline.addArc(tangent1End: points[1], tangent2End: points[2], radius: radius)
        outline.addArc(tangent1End: points[2], tangent2End: points[3], radius: radius)
        outline.addArc(tangent1End: points[3], tangent2End: points[0], radius: radius)
        outline.addArc(tangent1End: points[0], tangent2End: points[1], radius: radius)
        outline.closeSubpath()
        return outline
    }
}

extension PosterBezel {
    func strokeBorderGradient() -> some View {
        stroke(Theater.prism, lineWidth: 1.4)
            .padding(0.7)
            .accessibilityHidden(true)
    }
}
