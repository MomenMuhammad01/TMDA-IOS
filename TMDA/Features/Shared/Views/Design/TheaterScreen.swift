import SwiftUI

private struct TheaterScreen: ViewModifier {
    @Environment(\.colorScheme) private var scheme
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.layoutDirection) private var direction

    func body(content: Content) -> some View {
        content
            .background {
                GeometryReader { proxy in
                    let radius = min(620, max(260, proxy.size.width * 0.85))
                    let strength = contrast == .increased ? 0.66 : 1.0
                    let rtl = direction == .rightToLeft

                    ZStack {
                        Theater.background
                        spotlight(
                            scheme == .dark ? Theater.brightCyan : Theater.accent,
                            center: UnitPoint(x: rtl ? 0.92 : 0.08, y: 0.14),
                            radius: radius * 0.98, intensity: 0.23 * strength
                        )
                        spotlight(
                            scheme == .dark ? Theater.hotPink : Theater.secondaryAccent,
                            center: UnitPoint(x: rtl ? 0.02 : 0.98, y: 0.61),
                            radius: radius * 1.05, intensity: 0.22 * strength
                        )
                        spotlight(
                            Theater.brightCyan,
                            center: UnitPoint(x: rtl ? 0.82 : 0.18, y: 1.03),
                            radius: radius * 0.78, intensity: 0.10 * strength
                        )
                    }
                }
                .ignoresSafeArea()
                .accessibilityHidden(true)
            }
            .tint(Theater.accent)
    }

    private func spotlight(_ color: Color, center: UnitPoint, radius: CGFloat, intensity: Double) -> some View {
        RadialGradient(
            stops: [
                .init(color: color.opacity(intensity), location: 0),
                .init(color: color.opacity(intensity * 0.4), location: 0.46),
                .init(color: .clear, location: 1)
            ],
            center: center, startRadius: 0, endRadius: radius
        )
    }
}

extension View {
    func theaterScreen() -> some View { modifier(TheaterScreen()) }

    func theaterPanel(corner: CGFloat = Theater.corner) -> some View {
        let shape = RoundedRectangle(cornerRadius: corner)
        return background {
            shape.fill(Theater.panel)
                .overlay(alignment: .topLeading) {
                    LinearGradient(
                        colors: [Theater.accent.opacity(0.12), .clear, Theater.secondaryAccent.opacity(0.13)],
                        startPoint: .topLeading, endPoint: .bottomTrailing
                    )
                    .clipShape(shape)
                }
                .overlay { shape.strokeBorder(Theater.prism, lineWidth: 1) }
                .shadow(color: Theater.ink.opacity(0.18), radius: 14, y: 6)
        }
    }
}
