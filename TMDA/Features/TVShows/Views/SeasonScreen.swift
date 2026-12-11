import SwiftUI

struct SeasonScreen: View {
    @Environment(\.appLanguage) private var language
    @State var model: DetailModel<Season>
    let seriesID: Int
    let number: Int

    var body: some View {
        LoadPanel(model: model) { season in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 15) {
                    if let overview = season.overview?.nonBlank { Text(verbatim: overview) }
                    if let episodes = season.episodes, !episodes.isEmpty {
                        SectionHeading(title: language.text("Episodes"))
                        ForEach(episodes.uniqued(by: \.id)) { episode in
                            EpisodeRow(seriesID: seriesID, seasonNumber: number, episode: episode)
                        }
                    } else {
                        StateMessage(titleKey: "Episodes", bodyKey: "No episodes available.", symbol: "tv")
                    }
                }
                .frame(maxWidth: 720)
                .frame(maxWidth: .infinity)
            }
            .scrollIndicators(.hidden)
            .contentMargins(.all, Theater.gutter, for: .scrollContent)
        }
        .navigationTitle(language.season(number))
        .navigationBarTitleDisplayMode(.inline)
        .toolbarVisibility(.visible, for: .navigationBar)
        .theaterScreen()
    }
}
