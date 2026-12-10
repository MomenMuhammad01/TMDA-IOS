import Foundation

struct Review: Decodable, Identifiable, Hashable, Sendable {
    let id: String
    let author: String?
    let content: String?
    let createdAt: String?
    let authorDetails: AuthorDetails?

    struct AuthorDetails: Decodable, Hashable, Sendable {
        let rating: Double?
    }
}
