import Foundation

struct TMDBCatalogRemoteDataSource: Sendable {
    let client: AppClient

    func shelf(_ shelf: Shelf, page: Int, language: AppLanguage, bypassCache: Bool) async throws -> Page<CatalogItem> {
        let response: TMDBPage<TitlePayload> = try await client.send(
            TMDBAPI.request(shelf.path, query: languageQuery(language, page: page), bypassCache: bypassCache)
        )
        return response.map { $0.item(shelf.kind) }
    }

    func title(_ id: MediaID, language: AppLanguage) async throws -> TitleDetailsPayload {
        try await title(id, language: language, additions: "credits,videos,reviews,recommendations,similar")
    }

    func titleTranslation(_ id: MediaID, language: AppLanguage, includeTrailer: Bool) async throws -> TitleDetailsPayload {
        try await title(id, language: language, additions: includeTrailer ? "videos" : nil)
    }

    func season(seriesID: Int, number: Int, language: AppLanguage) async throws -> Season {
        try await client.send(TMDBAPI.request("tv/\(seriesID)/season/\(number)", query: languageQuery(language)))
    }

    func episode(seriesID: Int, season: Int, number: Int, language: AppLanguage) async throws -> Episode {
        let path = "tv/\(seriesID)/season/\(season)/episode/\(number)"
        let append = [URLQueryItem(name: "append_to_response", value: "videos")]
        return try await client.send(TMDBAPI.request(path, query: languageQuery(language) + append))
    }

    func related(_ kind: RelatedKind, to id: MediaID, page: Int, language: AppLanguage, refresh: Bool) async throws -> Page<CatalogItem> {
        let response: TMDBPage<TitlePayload> = try await client.send(
            TMDBAPI.request(id.path + "/" + kind.rawValue, query: languageQuery(language, page: page), bypassCache: refresh)
        )
        return response.map { $0.item(id.kind) }
    }

    func imageConfiguration() async throws -> ImageConfiguration {
        struct Configuration: Decodable, Sendable { let images: ImageConfiguration }
        let configuration: Configuration = try await client.send(TMDBAPI.request("configuration"))
        return configuration.images
    }

    private func title(_ id: MediaID, language: AppLanguage, additions: String?) async throws -> TitleDetailsPayload {
        var query = languageQuery(language)
        if let additions {
            query.append(URLQueryItem(name: "append_to_response", value: additions))
        }
        return try await client.send(TMDBAPI.request(id.path, query: query))
    }

    func search(_ text: String, kind: MediaKind, page: Int, language: AppLanguage) async throws -> Page<CatalogItem> {
        let query = languageQuery(language, page: page) + [
            URLQueryItem(name: "query", value: text),
            URLQueryItem(name: "include_adult", value: "false")
        ]
        let response: TMDBPage<TitlePayload> = try await client.send(TMDBAPI.request("search/" + kind.rawValue, query: query))
        return response.map { $0.item(kind) }
    }

    func person(_ id: Int, language: AppLanguage, includeFilmography: Bool) async throws -> PersonPayload {
        var query = languageQuery(language)
        if includeFilmography {
            query.append(URLQueryItem(name: "append_to_response", value: "combined_credits"))
        }
        return try await client.send(TMDBAPI.request("person/\(id)", query: query))
    }

    func reviews(_ id: MediaID, page: Int, language: AppLanguage, refresh: Bool) async throws -> Page<Review> {
        let response: TMDBPage<Review> = try await client.send(
            TMDBAPI.request(id.path + "/reviews", query: languageQuery(language, page: page), bypassCache: refresh)
        )
        return response.map { $0 }
    }
}
