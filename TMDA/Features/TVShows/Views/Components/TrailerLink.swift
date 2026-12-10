import SwiftUI

struct TrailerLink: View {
    @Environment(\.appLanguage) private var language
    @Environment(AppPresentation.self) private var presentation
    let url: URL

    var body: some View {
        Button { presentation.trailer = url } label: {
            Label(language.text("Watch Trailer"), systemImage: "play.fill")
                .font(.subheadline.weight(.semibold))
                .frame(minHeight: 30)
        }
        .buttonStyle(NeonButtonStyle(primary: true))
        .accessibilityIdentifier("episode-trailer")
    }
}
