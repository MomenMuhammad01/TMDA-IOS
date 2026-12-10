import Foundation

struct CastMember: Decodable, Identifiable, Sendable {
    let id: Int
    let name: String?
    let character: String?
    let profilePath: String?
}
