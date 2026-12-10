import Foundation

protocol CatalogRepository: Sendable {
    func shelf(_ shelf: Shelf, page: Int, language: AppLanguage, refresh: Bool) async throws -> Page<CatalogItem>
    func search(_ text: String, kind: MediaKind, page: Int, language: AppLanguage) async throws -> Page<CatalogItem>
    func title(_ id: MediaID, language: AppLanguage) async throws -> TitleDetails
    func related(_ kind: RelatedKind, to id: MediaID, page: Int, language: AppLanguage, refresh: Bool) async throws -> Page<CatalogItem>
    func reviews(_ id: MediaID, page: Int, language: AppLanguage, refresh: Bool) async throws -> Page<Review>
    func person(_ id: Int, language: AppLanguage) async throws -> PersonDetails
    func season(seriesID: Int, number: Int, language: AppLanguage) async throws -> Season
    func episode(seriesID: Int, season: Int, number: Int, language: AppLanguage) async throws -> Episode
    func imageConfiguration() async throws -> ImageConfiguration
}
