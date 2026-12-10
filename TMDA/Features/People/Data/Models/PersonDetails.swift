import Foundation

struct PersonDetails: Sendable {
    let name: String?
    let biography: String?
    let profile: String?
    let birthday: String?
    let deathday: String?
    let birthplace: String?
    let department: String?
    let movies: [CatalogItem]
    let television: [CatalogItem]
}
