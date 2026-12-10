import Foundation

struct TitleDetails: Sendable {
    let item: CatalogItem
    let tagline: String?
    let genres: [String]
    let runtime: Int?
    let status: String?
    let cast: [CastMember]
    let reviews: Page<Review>?
    let trailer: URL?
    let seasons: [SeasonSummary]
    let recommendations: Page<CatalogItem>?
    let similar: Page<CatalogItem>?
}
