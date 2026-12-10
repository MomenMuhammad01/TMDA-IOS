protocol ReviewRepository: Sendable {
    func reviews(_ id: MediaID, page: Int, language: AppLanguage, refresh: Bool) async throws -> Page<Review>
}

struct TMDBReviewRepository: ReviewRepository {
    let client: AppClient

    func reviews(_ id: MediaID, page: Int, language: AppLanguage, refresh: Bool) async throws -> Page<Review> {
        let response: TMDBPage<Review> = try await client.send(
            TMDBAPI.request(id.path + "/reviews", query: languageQuery(language, page: page), bypassCache: refresh)
        )
        return response.map { $0 }
    }
}
