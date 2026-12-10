struct TMDBCatalogRepository: CatalogRepository {
    let remote: TMDBCatalogRemoteDataSource

    func shelf(_ shelf: Shelf, page: Int, language: AppLanguage, refresh: Bool) async throws -> Page<CatalogItem> {
        try await remote.shelf(shelf, page: page, language: language, bypassCache: refresh)
    }

    func search(_ text: String, kind: MediaKind, page: Int, language: AppLanguage) async throws -> Page<CatalogItem> {
        try await remote.search(text, kind: kind, page: page, language: language)
    }

    func title(_ id: MediaID, language: AppLanguage) async throws -> TitleDetails {
        let response = try await remote.title(id, language: language)
        let needsOverview = response.title.overview?.nonBlank == nil
        let needsTrailer = response.videos?.results.trailerURL == nil
        var fallback: TitleDetailsPayload?
        if language == .arabic && (needsOverview || needsTrailer) {
            fallback = try? await remote.titleTranslation(id, language: .english, includeTrailer: needsTrailer)
        }
        try Task.checkCancellation()

        return TitleDetails(
            item: response.title.item(id.kind, fallbackOverview: fallback?.title.overview),
            tagline: response.tagline?.nonBlank,
            genres: response.genres?.compactMap { $0.name.nonBlank } ?? [],
            runtime: (response.runtime ?? response.episodeRunTime?.first).flatMap { $0 > 0 ? $0 : nil },
            status: response.status?.nonBlank,
            cast: (response.credits?.cast ?? []).uniqued(by: \.id),
            reviews: response.reviews?.map { $0 },
            trailer: response.videos?.results.trailerURL ?? fallback?.videos?.results.trailerURL,
            seasons: response.seasons ?? [],
            recommendations: response.recommendations?.map { $0.item(id.kind) },
            similar: response.similar?.map { $0.item(id.kind) }
        )
    }

    func season(seriesID: Int, number: Int, language: AppLanguage) async throws -> Season {
        try await remote.season(seriesID: seriesID, number: number, language: language)
    }

    func episode(seriesID: Int, season: Int, number: Int, language: AppLanguage) async throws -> Episode {
        let localized = try await remote.episode(seriesID: seriesID, season: season, number: number, language: language)
        guard language == .arabic, localized.overview?.nonBlank == nil || localized.trailer == nil else {
            return localized
        }
        let fallback = try? await remote.episode(seriesID: seriesID, season: season, number: number, language: .english)
        try Task.checkCancellation()
        return Episode(
            id: localized.id, name: localized.name?.nonBlank ?? fallback?.name,
            overview: localized.overview?.nonBlank ?? fallback?.overview,
            episodeNumber: localized.episodeNumber, airDate: localized.airDate, runtime: localized.runtime,
            stillPath: localized.stillPath ?? fallback?.stillPath, voteAverage: localized.voteAverage,
            videos: localized.trailer == nil ? fallback?.videos : localized.videos
        )
    }

    func related(_ kind: RelatedKind, to id: MediaID, page: Int, language: AppLanguage, refresh: Bool) async throws -> Page<CatalogItem> {
        try await remote.related(kind, to: id, page: page, language: language, refresh: refresh)
    }

    func reviews(_ id: MediaID, page: Int, language: AppLanguage, refresh: Bool) async throws -> Page<Review> {
        try await remote.reviews(id, page: page, language: language, refresh: refresh)
    }

    func imageConfiguration() async throws -> ImageConfiguration {
        try await remote.imageConfiguration()
    }

    func person(_ id: Int, language: AppLanguage) async throws -> PersonDetails {
        let response = try await remote.person(id, language: language, includeFilmography: true)
        var biography = response.biography?.nonBlank
        if biography == nil && language == .arabic {
            let fallback = try? await remote.person(id, language: .english, includeFilmography: false)
            biography = fallback?.biography?.nonBlank
        }
        try Task.checkCancellation()

        let credits = (response.combinedCredits?.cast ?? []) + (response.combinedCredits?.crew ?? [])
        return PersonDetails(
            name: response.name?.nonBlank,
            biography: biography,
            profile: response.profilePath,
            birthday: response.birthday,
            deathday: response.deathday,
            birthplace: response.placeOfBirth?.nonBlank,
            department: response.knownForDepartment?.nonBlank,
            movies: filmography(credits, kind: .movie),
            television: filmography(credits, kind: .tv)
        )
    }

    private func filmography(_ credits: [TitlePayload], kind: MediaKind) -> [CatalogItem] {
        credits.filter { $0.mediaType == kind.rawValue }
            .map { $0.item(kind) }
            .uniqued(by: \.id)
            .sorted { ($0.date ?? "", $0.id.value) > ($1.date ?? "", $1.id.value) }
    }
}
