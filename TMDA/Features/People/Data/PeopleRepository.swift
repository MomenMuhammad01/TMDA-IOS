import Foundation

protocol PeopleRepository: Sendable {
    func person(_ id: Int, language: AppLanguage) async throws -> PersonDetails
}

struct TMDBPeopleRepository: PeopleRepository {
    let client: HTTPClient

    func person(_ id: Int, language: AppLanguage) async throws -> PersonDetails {
        let response = try await fetchPerson(id, language: language, includeFilmography: true)
        var biography = response.biography?.nonBlank
        if biography == nil && language == .arabic {
            let fallback = try? await fetchPerson(id, language: .english, includeFilmography: false)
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

    private func fetchPerson(_ id: Int, language: AppLanguage, includeFilmography: Bool) async throws -> PersonPayload {
        var query = languageQuery(language)
        if includeFilmography {
            query.append(URLQueryItem(name: "append_to_response", value: "combined_credits"))
        }
        return try await client.send(APIConfiguration.request("person/\(id)", query: query))
    }
}

private struct PersonPayload: Decodable, Sendable {
    let name: String?
    let biography: String?
    let profilePath: String?
    let birthday: String?
    let deathday: String?
    let placeOfBirth: String?
    let knownForDepartment: String?
    let combinedCredits: Credits?

    struct Credits: Decodable {
        let cast: [TitlePayload]?
        let crew: [TitlePayload]?
    }
}
