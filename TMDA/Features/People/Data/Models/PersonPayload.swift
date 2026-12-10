import Foundation

struct PersonPayload: Decodable, Sendable {
    let name: String?
    let biography: String?
    let profilePath: String?
    let birthday: String?
    let deathday: String?
    let placeOfBirth: String?
    let knownForDepartment: String?
    let combinedCredits: Credits?

    struct Credits: Decodable {
        let cast: [TitlePayload]?
        let crew: [TitlePayload]?
    }
}
