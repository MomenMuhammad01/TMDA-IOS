import SwiftUI

struct StateMessage: View {
    @Environment(\.appLanguage) private var language
    let titleKey: String
    let bodyKey: String
    let symbol: String
    var retry: (() -> Void)?

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: symbol)
                .font(.title)
                .foregroundStyle(Theater.accent)
                .frame(width: 61, height: 61)
                .background(Circle().strokeBorder(Theater.prism))
                .shadow(color: Theater.brightCyan.opacity(0.28), radius: 10)
                .accessibilityHidden(true)
            Text(verbatim: language.text(titleKey))
                .font(.headline)
            Text(verbatim: language.text(bodyKey))
                .font(.subheadline)
                .foregroundStyle(.secondary)
            if let retry {
                Button(action: retry) { Text(verbatim: language.text("Try Again")) }
                    .buttonStyle(.bordered)
            }
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: 440)
        .padding(24)
        .theaterPanel()
        .padding(.horizontal, 4)
        .frame(maxWidth: .infinity)
    }
}
