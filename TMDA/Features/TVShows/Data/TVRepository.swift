import Foundation

protocol TVRepository: Sendable {
    func shelf(_ shelf: TVShelf, page: Int, language: AppLanguage, refresh: Bool) async throws -> Page<CatalogItem>
    func details(_ id: Int, language: AppLanguage) async throws -> TVDetails
    func related(_ kind: RelatedKind, to id: Int, page: Int, language: AppLanguage, refresh: Bool) async throws -> Page<CatalogItem>
    func season(seriesID: Int, number: Int, language: AppLanguage) async throws -> Season
    func episode(seriesID: Int, season: Int, number: Int, language: AppLanguage) async throws -> Episode
}

struct TMDBTVRepository: TVRepository {
    let client: HTTPClient

    func shelf(_ shelf: TVShelf, page: Int, language: AppLanguage, refresh: Bool) async throws -> Page<CatalogItem> {
        let response: TMDBPage<TitlePayload> = try await client.send(
            APIConfiguration.request(shelf.path, query: languageQuery(language, page: page), bypassCache: refresh)
        )
        return response.map { $0.item(.tv) }
    }

    func details(_ id: Int, language: AppLanguage) async throws -> TVDetails {
        let path = "tv/\(id)"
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

        return TVDetails(
            item: content.title.item(.tv, fallbackOverview: fallback?.title.overview),
            tagline: content.tagline?.nonBlank,
            genres: content.genres?.compactMap { $0.name.nonBlank } ?? [],
            runtime: (response.episodeRunTime?.first).flatMap { $0 > 0 ? $0 : nil },
            cast: (content.credits?.cast ?? []).uniqued(by: \.id),
            reviews: content.reviews?.map { $0 },
            trailer: trailer ?? fallback?.videos?.results.trailerURL,
            seasons: response.seasons ?? [],
            recommendations: content.recommendations?.map { $0.item(.tv) },
            similar: content.similar?.map { $0.item(.tv) }
        )
    }

    func related(_ kind: RelatedKind, to id: Int, page: Int, language: AppLanguage, refresh: Bool) async throws -> Page<CatalogItem> {
        let response: TMDBPage<TitlePayload> = try await client.send(
            APIConfiguration.request("tv/\(id)/" + kind.rawValue, query: languageQuery(language, page: page), bypassCache: refresh)
        )
        return response.map { $0.item(.tv) }
    }

    func season(seriesID: Int, number: Int, language: AppLanguage) async throws -> Season {
        try await client.send(APIConfiguration.request("tv/\(seriesID)/season/\(number)", query: languageQuery(language)))
    }

    func episode(seriesID: Int, season: Int, number: Int, language: AppLanguage) async throws -> Episode {
        let localized = try await fetchEpisode(seriesID: seriesID, season: season, number: number, language: language)
        guard language == .arabic, localized.overview?.nonBlank == nil || localized.trailer == nil else {
            return localized
        }
        let fallback = try? await fetchEpisode(seriesID: seriesID, season: season, number: number, language: .english)
        try Task.checkCancellation()
        return Episode(
            id: localized.id, name: localized.name?.nonBlank ?? fallback?.name,
            overview: localized.overview?.nonBlank ?? fallback?.overview,
            episodeNumber: localized.episodeNumber, airDate: localized.airDate, runtime: localized.runtime,
            stillPath: localized.stillPath ?? fallback?.stillPath, voteAverage: localized.voteAverage,
            videos: localized.trailer == nil ? fallback?.videos : localized.videos
        )
    }

    private func fetchEpisode(seriesID: Int, season: Int, number: Int, language: AppLanguage) async throws -> Episode {
        let path = "tv/\(seriesID)/season/\(season)/episode/\(number)"
        let append = [URLQueryItem(name: "append_to_response", value: "videos")]
        return try await client.send(APIConfiguration.request(path, query: languageQuery(language) + append))
    }

    private struct DetailResponse: Decodable, Sendable {
        let content: TitleSectionsPayload
        let episodeRunTime: [Int]?
        let seasons: [SeasonSummary]?

        private enum CodingKeys: String, CodingKey { case episodeRunTime, seasons }

        init(from decoder: Decoder) throws {
            content = try TitleSectionsPayload(from: decoder)
            let values = try decoder.container(keyedBy: CodingKeys.self)
            episodeRunTime = try values.decodeIfPresent([Int].self, forKey: .episodeRunTime)
            seasons = try values.decodeIfPresent([SeasonSummary].self, forKey: .seasons)
        }
    }
}
