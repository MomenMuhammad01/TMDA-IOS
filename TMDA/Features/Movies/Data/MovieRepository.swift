import Foundation

protocol MovieRepository: Sendable {
    func shelf(_ shelf: MovieShelf, page: Int, language: AppLanguage, refresh: Bool) async throws -> Page<CatalogItem>
    func details(_ id: Int, language: AppLanguage) async throws -> MovieDetails
    func related(_ kind: RelatedKind, to id: Int, page: Int, language: AppLanguage, refresh: Bool) async throws -> Page<CatalogItem>
}

struct TMDBMovieRepository: MovieRepository {
    let client: HTTPClient

    func shelf(_ shelf: MovieShelf, page: Int, language: AppLanguage, refresh: Bool) async throws -> Page<CatalogItem> {
        let response: TMDBPage<TitlePayload> = try await client.send(
            APIConfiguration.request(shelf.path, query: languageQuery(language, page: page), bypassCache: refresh)
        )
        return response.map { $0.item(.movie) }
    }

    func details(_ id: Int, language: AppLanguage) async throws -> MovieDetails {
        let path = "movie/\(id)"
        let additions = URLQueryItem(name: "append_to_response", value: "credits,videos,reviews,recommendations,similar")
        let response: DetailResponse = try await client.send(
            APIConfiguration.request(path, query: languageQuery(language) + [additions])
        )
        let content = response.content
        let trailer = content.videos?.results.trailerURL
        var fallback: TitleSectionsPayload?
        if language == .arabic && (content.title.overview?.nonBlank == nil || trailer == nil) {
            var query = languageQuery(.english)
            if trailer == nil { query.append(URLQueryItem(name: "append_to_response", value: "videos")) }
            fallback = try? await client.send(APIConfiguration.request(path, query: query))
        }
        try Task.checkCancellation()

        return MovieDetails(
            item: content.title.item(.movie, fallbackOverview: fallback?.title.overview),
            tagline: content.tagline?.nonBlank,
            genres: content.genres?.compactMap { $0.name.nonBlank } ?? [],
            runtime: (response.runtime).flatMap { $0 > 0 ? $0 : nil },
            cast: (content.credits?.cast ?? []).uniqued(by: \.id),
            reviews: content.reviews?.map { $0 },
            trailer: trailer ?? fallback?.videos?.results.trailerURL,
            recommendations: content.recommendations?.map { $0.item(.movie) },
            similar: content.similar?.map { $0.item(.movie) }
        )
    }

    func related(_ kind: RelatedKind, to id: Int, page: Int, language: AppLanguage, refresh: Bool) async throws -> Page<CatalogItem> {
        let response: TMDBPage<TitlePayload> = try await client.send(
            APIConfiguration.request("movie/\(id)/" + kind.rawValue, query: languageQuery(language, page: page), bypassCache: refresh)
        )
        return response.map { $0.item(.movie) }
    }

    private struct DetailResponse: Decodable, Sendable {
        let content: TitleSectionsPayload
        let runtime: Int?

        private enum CodingKeys: String, CodingKey { case runtime }

        init(from decoder: Decoder) throws {
            content = try TitleSectionsPayload(from: decoder)
            let values = try decoder.container(keyedBy: CodingKeys.self)
            runtime = try values.decodeIfPresent(Int.self, forKey: .runtime)
        }
    }
}
