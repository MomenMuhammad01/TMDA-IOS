import SwiftUI

struct TVShowCoverShape: Shape {
    static func edgeDepth(forHeight height: CGFloat) -> CGFloat {
        min(height * 0.11, 52)
    }

    func path(in rect: CGRect) -> Path {
        let depth = Self.edgeDepth(forHeight: rect.height)
        var path = Path()
        path.move(to: rect.origin)
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        let raisedEdge = rect.maxY - depth
        let shoulder = rect.width * 0.24

        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.addQuadCurve(
            to: CGPoint(x: rect.maxX - shoulder, y: raisedEdge),
            control: CGPoint(x: rect.maxX - shoulder * 0.42, y: raisedEdge)
        )
        path.addLine(to: CGPoint(x: rect.minX + shoulder, y: raisedEdge))
        path.addQuadCurve(
            to: CGPoint(x: rect.minX, y: rect.maxY),
            control: CGPoint(x: rect.minX + shoulder * 0.42, y: raisedEdge)
        )
        path.closeSubpath()
        return path
    }
}
