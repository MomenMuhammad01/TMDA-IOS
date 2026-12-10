import Foundation

struct Season: Decodable, Sendable {
    let name: String?
    let overview: String?
    let posterPath: String?
    let episodes: [Episode]?
}
