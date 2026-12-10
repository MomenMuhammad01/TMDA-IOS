import Foundation

struct SeasonSummary: Decodable, Hashable, Identifiable, Sendable {
    let id: Int
    let name: String?
    let seasonNumber: Int
    let episodeCount: Int?
    let posterPath: String?
    let airDate: String?
}
