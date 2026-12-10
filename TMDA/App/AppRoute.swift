import SwiftUI

enum AppRoute: Hashable {
    case item(MediaID)
    case movies(SeeAllMoviesScreen.Source, LocalizedPage<CatalogItem>)
    case television(SeeAllTVShowsScreen.Source, LocalizedPage<CatalogItem>)
    case reviews(MediaID, LocalizedPage<Review>)
    case seasons(seriesID: Int, summaries: [SeasonSummary])
    case season(Int, Int)
    case episode(Int, Int, Int)
    case watchlist(MediaKind)
    case about
}

extension View {
    func appTabRoot() -> some View {
        navigationBarTitleDisplayMode(.inline)
        .toolbarVisibility(.hidden, for: .navigationBar)
        .overlay(alignment: .bottom) { TabBarLighting() }
        .navigationDestination(for: AppRoute.self) { route in
            switch route {
            case .item(let id):
                switch id.kind {
                case .movie: MovieDetailsScreen(id: id.value)
                case .tv: TVDetailsScreen(id: id.value)
                case .person: PersonScreen(id: id.value)
                }
            case .movies(let source, let initial):
                SeeAllMoviesScreen(source: source, initial: initial)
            case .television(let source, let initial):
                SeeAllTVShowsScreen(source: source, initial: initial)
            case .reviews(let id, let initial):
                ReviewsScreen(id: id, initial: initial)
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
