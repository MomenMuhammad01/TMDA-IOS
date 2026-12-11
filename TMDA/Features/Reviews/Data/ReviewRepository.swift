protocol ReviewRepository: Sendable {
    func reviews(_ id: MediaID, page: Int, language: AppLanguage, refresh: Bool) async throws -> Page<Review>
}

struct TMDBReviewRepository: ReviewRepository {
    let client: HTTPClient

    func reviews(_ id: MediaID, page: Int, language: AppLanguage, refresh: Bool) async throws -> Page<Review> {
        let response: TMDBPage<Review> = try await client.send(
            APIConfiguration.request(id.path + "/reviews", query: languageQuery(language, page: page), bypassCache: refresh)
        )
        return response.map { $0 }
    }
}
