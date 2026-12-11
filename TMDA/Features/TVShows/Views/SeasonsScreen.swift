import SwiftUI

struct SeasonsScreen: View {
    @Environment(\.appLanguage) private var language
    let seriesID: Int
    let seasons: [SeasonSummary]

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 12) {
                ForEach(seasons) { season in
                    SeasonRow(seriesID: seriesID, season: season)
                }
            }
            .frame(maxWidth: 720)
            .frame(maxWidth: .infinity)
        }
        .scrollIndicators(.hidden)
        .contentMargins(.all, Theater.gutter, for: .scrollContent)
        .navigationTitle(language.text("All Seasons"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbarVisibility(.visible, for: .navigationBar)
        .theaterScreen()
    }
}
