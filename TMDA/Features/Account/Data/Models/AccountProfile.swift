import Foundation

struct AccountProfile: Decodable, Sendable {
    let id: Int
    let username: String
    let name: String?
    let avatar: Avatar?

    var displayName: String { name?.nonBlank ?? username }
    var image: String? { avatar?.tmdb?.avatarPath }

    struct Avatar: Decodable, Sendable {
        let tmdb: Image?
        struct Image: Decodable, Sendable { let avatarPath: String? }
    }
}
