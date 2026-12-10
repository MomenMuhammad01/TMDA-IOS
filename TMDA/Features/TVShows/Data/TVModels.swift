import Foundation

struct TVDetails: Sendable {
    let item: CatalogItem
    let tagline: String?
    let genres: [String]
    let runtime: Int?
    let cast: [CastMember]
    let reviews: Page<Review>?
    let trailer: URL?
    let seasons: [SeasonSummary]
    let recommendations: Page<CatalogItem>?
    let similar: Page<CatalogItem>?
}

enum TVShelf: String, CaseIterable, Identifiable, Sendable {
    case airingToday = "airing_today"
    case onTheAir = "on_the_air"
    case popularTV = "popular"
    case topTV = "top_rated"

    var id: Self { self }
    var path: String { "tv/" + rawValue }

    var titleKey: String {
        switch self {
        case .airingToday: "Airing Today"
        case .onTheAir: "On the Air"
        case .popularTV: "Popular"
        case .topTV: "Top Rated"
        }
    }
}

struct SeasonSummary: Decodable, Hashable, Identifiable, Sendable {
    let id: Int
    let name: String?
    let seasonNumber: Int
    let episodeCount: Int?
    let posterPath: String?
    let airDate: String?
}

struct Season: Decodable, Sendable {
    let name: String?
    let overview: String?
    let posterPath: String?
    let episodes: [Episode]?
}

struct Episode: Decodable, Identifiable, Sendable {
    let id: Int
    let name: String?
    let overview: String?
    let episodeNumber: Int
    let airDate: String?
    let runtime: Int?
    let stillPath: String?
    let voteAverage: Double?
    let videos: Results<Video>?

    var trailer: URL? { videos?.results.trailerURL }
}
