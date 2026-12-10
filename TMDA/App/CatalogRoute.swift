import SwiftUI

enum CatalogRoute: Hashable {
    case item(MediaID)
    case shelf(Shelf)
    case related(MediaID, RelatedKind)
    case reviews(MediaID)
    case seasons(seriesID: Int, summaries: [SeasonSummary])
    case season(Int, Int)
    case episode(Int, Int, Int)
    case watchlist(MediaKind)
    case about
}

extension View {
    func catalogTabRoot() -> some View {
        navigationBarTitleDisplayMode(.inline)
        .toolbarVisibility(.hidden, for: .navigationBar)
        .overlay(alignment: .bottom) { TabBarLighting() }
        .navigationDestination(for: CatalogRoute.self) { route in
            switch route {
            case .item(let id):
                switch id.kind {
                case .movie: MovieDetailsScreen(id: id.value)
                case .tv: TVDetailsScreen(id: id.value)
                case .person: PersonScreen(id: id.value)
                }
            case .shelf(let shelf):
                CatalogLibraryScreen(source: .shelf(shelf))
            case .related(let id, let kind):
                CatalogLibraryScreen(source: .related(id, kind))
            case .reviews(let id):
                ReviewsScreen(id: id)
            case .seasons(let seriesID, let summaries):
                SeasonsScreen(seriesID: seriesID, seasons: summaries)
            case .season(let series, let number):
                SeasonScreen(seriesID: series, number: number)
            case .episode(let series, let season, let episode):
                EpisodeScreen(seriesID: series, season: season, number: episode)
            case .watchlist(let kind):
                WatchlistScreen(kind: kind)
            case .about:
                AboutScreen()
            }
        }
    }
}
