import SwiftUI

struct EpisodeRow: View {
    @Environment(\.appLanguage) private var language
    let seriesID: Int
    let seasonNumber: Int
    let episode: Episode

    var body: some View {
        NavigationLink(value: CatalogRoute.episode(seriesID, seasonNumber, episode.episodeNumber)) {
            HStack(alignment: .center, spacing: 12) {
                Artwork(path: episode.stillPath, kind: .still)
                    .frame(width: 87, height: 54)
                    .clipShape(.rect(cornerRadius: 8))
                VStack(alignment: .leading, spacing: 4) {
                    Text(verbatim: language.episode(episode.episodeNumber))
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Theater.accent)
                    if let name = episode.name?.nonBlank {
                        Text(verbatim: name)
                            .font(.headline)
                    }
                    if let date = language.date(episode.airDate) {
                        Text(verbatim: date)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                Spacer(minLength: 2)
                Image(systemName: "chevron.forward").foregroundStyle(.secondary)
                    .accessibilityHidden(true)
            }
            .padding(10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .theaterPanel(corner: 14)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("episode-\(episode.episodeNumber)")
    }
}
