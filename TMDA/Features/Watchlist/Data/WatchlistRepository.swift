import Foundation

protocol WatchlistRepository: Sendable {
    func watchlist(_ kind: MediaKind, session: AccountSession, page: Int, language: AppLanguage) async throws -> Page<CatalogItem>
    func contains(_ id: MediaID, session: AccountSession) async throws -> Bool
    func setWatchlist(_ saved: Bool, id: MediaID, session: AccountSession) async throws
}

struct TMDBWatchlistRepository: WatchlistRepository {
    let client: HTTPClient

    func watchlist(
        _ kind: MediaKind, session: AccountSession, page: Int, language: AppLanguage
    ) async throws -> Page<CatalogItem> {
        guard kind != .person else { throw AppError.invalidResponse }
        let category = kind == .movie ? "movies" : "tv"
        let query = languageQuery(language, page: page) + [URLQueryItem(name: "sort_by", value: "created_at.desc")]
        let response: TMDBPage<TitlePayload> = try await client.send(
            APIConfiguration.request("account/\(session.profile.id)/watchlist/\(category)", query: query, sessionID: session.id)
        )
        return response.map { $0.item(kind) }
    }

    func contains(_ id: MediaID, session: AccountSession) async throws -> Bool {
        struct AccountState: Decodable, Sendable { let watchlist: Bool }
        guard id.kind != .person else { throw AppError.invalidResponse }
        let state: AccountState = try await client.send(
            APIConfiguration.request(id.path + "/account_states", sessionID: session.id)
        )
        return state.watchlist
    }

    func setWatchlist(_ saved: Bool, id: MediaID, session: AccountSession) async throws {
        struct Body: Encodable, Sendable {
            let mediaType: String
            let mediaId: Int
            let watchlist: Bool
        }
        guard id.kind != .person else { throw AppError.invalidResponse }
        let _: TMDBMutation = try await client.send(
            APIConfiguration.request("account/\(session.profile.id)/watchlist", method: .post, sessionID: session.id),
            body: Body(mediaType: id.kind.rawValue, mediaId: id.value, watchlist: saved)
        )
    }
}
