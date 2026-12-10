import SwiftUI

struct FloatingTrailerControl: View {
    static let diameter: CGFloat = 56

    @Environment(\.appLanguage) private var language
    @Environment(AppPresentation.self) private var presentation
    @State private var showsUnavailable = false
    let url: URL?

    var body: some View {
        Group {
            if let url {
                Button { presentation.trailer = url } label: { playIcon }
                    .accessibilityLabel(language.text("Watch Trailer"))
            } else {
                Button {
                    showsUnavailable = true
                } label: {
                    playIcon.opacity(0.72)
                }
                .accessibilityLabel(language.text("Trailer Unavailable"))
                .alert(language.text("Trailer Unavailable"), isPresented: $showsUnavailable) {
                    Button(language.text("OK"), role: .cancel) {}
                } message: {
                    Text(verbatim: language.text("No playable trailer is available for this title."))
                }
            }
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("title-trailer")
    }

    private var playIcon: some View {
        Image(systemName: "play.fill")
            .font(.system(size: 20, weight: .semibold))
            .offset(x: 1)
            .foregroundStyle(.white)
            .shadow(color: .black.opacity(0.68), radius: 2, y: 1)
            .frame(width: Self.diameter, height: Self.diameter)
            .overlay { Circle().strokeBorder(Theater.prism, lineWidth: 1.8) }
            .shadow(color: Theater.brightCyan.opacity(0.28), radius: 10, x: -3)
            .shadow(color: Theater.hotPink.opacity(0.30), radius: 11, x: 3)
            .contentShape(Circle())
    }
}
