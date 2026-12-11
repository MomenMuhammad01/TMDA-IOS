import Foundation

protocol SearchRepository: Sendable {
    func search(_ text: String, kind: MediaKind, page: Int, language: AppLanguage) async throws -> Page<CatalogItem>
}

struct TMDBSearchRepository: SearchRepository {
    let client: HTTPClient

    func search(_ text: String, kind: MediaKind, page: Int, language: AppLanguage) async throws -> Page<CatalogItem> {
        let query = languageQuery(language, page: page) + [
            URLQueryItem(name: "query", value: text),
            URLQueryItem(name: "include_adult", value: "false")
        ]
        let response: TMDBPage<TitlePayload> = try await client.send(APIConfiguration.request("search/" + kind.rawValue, query: query))
        return response.map { $0.item(kind) }
    }
}
