import SwiftUI

struct SeasonsSection: View {
    @Environment(\.appLanguage) private var language
    let seriesID: Int
    let seasons: [SeasonSummary]
    private let previewLimit = 3

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeading(title: language.text("Seasons")) {
                if seasons.count > previewLimit {
                    NavigationLink(value: CatalogRoute.seasons(seriesID: seriesID, summaries: seasons)) {
                        HStack(spacing: 5) {
                            Text(verbatim: language.text("See All"))
                            Image(systemName: "chevron.forward")
                                .imageScale(.small)
                                .accessibilityHidden(true)
                        }
                        .font(.subheadline.weight(.semibold))
                        .frame(minHeight: 44)
                    }
                    .accessibilityLabel(language.text("All Seasons"))
                    .accessibilityIdentifier("all-seasons")
                }
            }
            ForEach(seasons.prefix(previewLimit)) { season in
                SeasonRow(seriesID: seriesID, season: season)
            }
        }
        .padding(.horizontal, Theater.gutter)
    }
}
