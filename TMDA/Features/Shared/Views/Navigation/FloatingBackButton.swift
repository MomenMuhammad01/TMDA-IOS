import SwiftUI

struct FloatingBackButton: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.appLanguage) private var language
    let identifier: String

    var body: some View {
        Button {
            dismiss()
        } label: {
            Image(systemName: "chevron.backward")
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 44, height: 44)
                .background {
                    Circle().fill(.regularMaterial)
                        .environment(\.colorScheme, .dark)
                }
                .overlay { Circle().strokeBorder(.white.opacity(0.18)) }
                .shadow(color: .black.opacity(0.26), radius: 8, y: 3)
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(language.text("Back"))
        .accessibilityIdentifier(identifier)
    }
}
