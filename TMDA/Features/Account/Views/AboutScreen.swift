import SwiftUI

struct AboutScreen: View {
    @Environment(\.appLanguage) private var language

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 21) {
                Text(verbatim: language.text("Discover movies, TV shows, and the people behind them."))
                    .foregroundStyle(.secondary)
                Divider()
                SectionHeading(title: language.text("Credits"))
                BrowserLink(destination: URL(string: "https://www.themoviedb.org")!) {
                    Image(.tmdbLogo)
                        .resizable()
                        .scaledToFit()
                        .frame(width: 106)
                        .padding(.vertical, 9)
                        .accessibilityLabel(language.text("The Movie Database"))
                }
                Text(verbatim: language.text("This product uses the TMDB API but is not endorsed or certified by TMDB."))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: 650, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
        .scrollIndicators(.hidden)
        .contentMargins(.all, Theater.gutter, for: .scrollContent)
        .navigationTitle(language.text("About"))
        .theaterScreen()
    }
}
