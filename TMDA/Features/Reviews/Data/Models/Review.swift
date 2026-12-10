import Foundation

struct Review: Decodable, Identifiable, Sendable {
    let id: String
    let author: String?
    let content: String?
    let createdAt: String?
    let authorDetails: AuthorDetails?

    struct AuthorDetails: Decodable, Sendable {
        let rating: Double?
    }
}
