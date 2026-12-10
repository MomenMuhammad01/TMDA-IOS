import SwiftUI

struct SeasonRow: View {
    @Environment(\.appLanguage) private var language
    let seriesID: Int
    let season: SeasonSummary

    var body: some View {
        NavigationLink(value: CatalogRoute.season(seriesID, season.seasonNumber)) {
            HStack(alignment: .center, spacing: 13) {
                Artwork(path: season.posterPath, kind: .poster)
                    .frame(width: 45, height: 64)
                    .clipShape(.rect(cornerRadius: 7))
                VStack(alignment: .leading, spacing: 5) {
                    Text(verbatim: season.name?.nonBlank ?? language.season(season.seasonNumber))
                        .font(.headline)
                    if let count = season.episodeCount {
                        Text(verbatim: language.episodes(count))
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
                Spacer(minLength: 4)
                Image(systemName: "chevron.forward").foregroundStyle(.secondary)
                    .accessibilityHidden(true)
            }
            .padding(9)
            .frame(maxWidth: .infinity, alignment: .leading)
            .theaterPanel(corner: 13)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("season-\(season.seasonNumber)")
    }
}
