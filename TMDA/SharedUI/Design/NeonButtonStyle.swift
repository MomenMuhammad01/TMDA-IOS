import SwiftUI

struct NeonButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    var primary = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.subheadline.weight(.bold))
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .frame(minHeight: 46)
            .foregroundStyle(primary ? Theater.ink : Theater.brightCyan)
            .background {
                Capsule()
                    .fill(primary ? Theater.brightCyan : Theater.nightPanel)
                    .overlay {
                        Capsule().strokeBorder(Theater.prism, lineWidth: primary ? 1 : 1.3)
                    }
                    .shadow(color: Theater.brightCyan.opacity(primary ? 0.38 : 0.18), radius: 11)
                    .shadow(color: Theater.hotPink.opacity(primary ? 0.19 : 0.10), radius: 9, x: 4, y: 3)
            }
            .opacity(!isEnabled ? 0.55 : (configuration.isPressed ? 0.76 : 1))
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.97 : 1)
            .animation(reduceMotion ? nil : .easeOut(duration: 0.16), value: configuration.isPressed)
    }
}
