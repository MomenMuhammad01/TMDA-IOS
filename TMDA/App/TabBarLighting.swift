import SwiftUI

struct TabBarLighting: View {
    @Environment(\.colorScheme) private var scheme
    @Environment(\.colorSchemeContrast) private var contrast

    var body: some View {
        let strength = contrast == .increased ? 0.5 : 1.0
        let opacity = (scheme == .dark ? 0.24 : 0.13) * strength

        LinearGradient(
            colors: [Theater.accent.opacity(opacity), .clear, Theater.secondaryAccent.opacity(opacity)],
            startPoint: .leading, endPoint: .trailing
        )
        .frame(height: 145)
        .mask {
            LinearGradient(colors: [.clear, .black], startPoint: .top, endPoint: .bottom)
        }
        .ignoresSafeArea(.container, edges: .bottom)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
