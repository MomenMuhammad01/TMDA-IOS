import SwiftUI

struct MovieCoverShape: Shape {
    static func edgeDepth(forHeight height: CGFloat) -> CGFloat {
        min(height * 0.14, 36)
    }

    func path(in rect: CGRect) -> Path {
        let depth = Self.edgeDepth(forHeight: rect.height)
        var path = Path()
        path.move(to: rect.origin)
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY - depth))
        path.addQuadCurve(
            to: CGPoint(x: rect.minX, y: rect.maxY - depth),
            control: CGPoint(x: rect.midX, y: rect.maxY + depth)
        )
        path.closeSubpath()
        return path
    }
}
