import Foundation

struct MovieDetails: Sendable {
    let item: CatalogItem
    let tagline: String?
    let genres: [String]
    let runtime: Int?
    let cast: [CastMember]
    let reviews: Page<Review>?
    let trailer: URL?
    let recommendations: Page<CatalogItem>?
    let similar: Page<CatalogItem>?
}

enum MovieShelf: String, CaseIterable, Identifiable, Sendable {
    case nowPlaying = "now_playing"
    case upcoming = "upcoming"
    case popularMovies = "popular"
    case topMovies = "top_rated"

    var id: Self { self }
    var path: String { "movie/" + rawValue }

    var titleKey: String {
        switch self {
        case .nowPlaying: "Now Playing"
        case .upcoming: "Coming Soon"
        case .popularMovies: "Popular"
        case .topMovies: "Top Rated"
        }
    }
}
