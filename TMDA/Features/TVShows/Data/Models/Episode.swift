import Foundation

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
