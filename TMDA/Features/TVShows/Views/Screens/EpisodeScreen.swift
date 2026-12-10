import SwiftUI

struct EpisodeScreen: View {
    @Environment(AppServices.self) private var services
    @Environment(\.appLanguage) private var language
    @State private var model = DetailModel<Episode>()
    let seriesID: Int
    let season: Int
    let number: Int

    var body: some View {
        LoadPanel(model: model) { language in
            try await services.television.episode(seriesID: seriesID, season: season, number: number, language: language)
        } content: { episode in
            ScrollView {
                VStack(alignment: .leading, spacing: 15) {
                    Artwork(path: episode.stillPath, kind: .still)
                        .aspectRatio(16 / 9.0, contentMode: .fit)
                        .clipShape(.rect(cornerRadius: Theater.corner))
                        .overlay { RoundedRectangle(cornerRadius: Theater.corner).strokeBorder(Theater.prism, lineWidth: 1.4) }
                        .shadow(color: Theater.hotPink.opacity(0.24), radius: 14, y: 5)
                    Text(verbatim: episode.name?.nonBlank ?? language.episode(number))
                        .font(.system(.largeTitle, design: .rounded, weight: .heavy))
                        .accessibilityAddTraits(.isHeader)
                        .accessibilityIdentifier("episode-heading")
                    if let date = language.date(episode.airDate) {
                        Label(date, systemImage: "calendar")
                            .foregroundStyle(.secondary)
                    }
                    if let runtime = episode.runtime, runtime > 0 {
                        Label(
                            Duration.seconds(runtime * 60).formatted(
                                .units(allowed: [.hours, .minutes], width: .abbreviated).locale(language.locale)
                            ),
                            systemImage: "clock"
                        )
                        .foregroundStyle(.secondary)
                    }
                    if let score = episode.voteAverage, score > 0 { ScoreView(value: score) }
                    if let url = episode.trailer { TrailerLink(url: url) }
                    SectionHeading(title: language.text("Overview"))
                    Text(verbatim: episode.overview?.nonBlank ?? language.text("No overview available."))
                }
                .frame(maxWidth: 720)
                .frame(maxWidth: .infinity, alignment: .center)
            }
            .scrollIndicators(.hidden)
            .contentMargins(.all, Theater.gutter, for: .scrollContent)
        }
        .navigationTitle(language.episode(number))
        .navigationBarTitleDisplayMode(.inline)
        .theaterScreen()
    }
}
