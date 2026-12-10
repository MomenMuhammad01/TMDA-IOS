import Foundation

enum Shelf: String, CaseIterable, Identifiable, Sendable {
    case nowPlaying, upcoming, popularMovies, topMovies
    case airingToday, onTheAir, popularTV, topTV

    var id: Self { self }
    var kind: MediaKind {
        switch self {
        case .nowPlaying, .upcoming, .popularMovies, .topMovies: .movie
        default: .tv
        }
    }

    var titleKey: String {
        switch self {
        case .nowPlaying: "Now Playing"
        case .upcoming: "Coming Soon"
        case .popularMovies, .popularTV: "Popular"
        case .topMovies, .topTV: "Top Rated"
        case .airingToday: "Airing Today"
        case .onTheAir: "On the Air"
        }
    }

    var path: String {
        let category: String = switch self {
        case .nowPlaying: "now_playing"
        case .upcoming: "upcoming"
        case .popularMovies, .popularTV: "popular"
        case .topMovies, .topTV: "top_rated"
        case .airingToday: "airing_today"
        case .onTheAir: "on_the_air"
        }
        return kind.rawValue + "/" + category
    }
}
