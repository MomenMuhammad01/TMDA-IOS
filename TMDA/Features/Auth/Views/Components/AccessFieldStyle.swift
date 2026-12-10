import SwiftUI

struct AccessFieldStyle: ViewModifier {
    let isFocused: Bool

    func body(content: Content) -> some View {
        content
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .frame(minHeight: 47)
            .background(Theater.background.opacity(0.75), in: .rect(cornerRadius: 13))
            .overlay {
                RoundedRectangle(cornerRadius: 13).strokeBorder(isFocused ? Theater.accent : Theater.edge)
            }
            .shadow(color: isFocused ? Theater.brightCyan.opacity(0.18) : .clear, radius: 7)
    }
}
