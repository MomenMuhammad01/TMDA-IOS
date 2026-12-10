import Foundation

struct TMDBAccountRemoteDataSource: Sendable {
    let client: AppClient

    func profile(sessionID: String) async throws -> AccountProfile {
        try await client.send(TMDBAPI.request("account", sessionID: sessionID))
    }

    func signIn(username: String, password: String) async throws -> String {
        struct Token: Decodable, Sendable { let requestToken: String }
        struct LoginBody: Encodable, Sendable {
            let username: String
            let password: String
            let requestToken: String
        }
        struct TokenBody: Encodable, Sendable { let requestToken: String }
        struct Session: Decodable, Sendable { let sessionId: String }

        let token: Token = try await client.send(TMDBAPI.request("authentication/token/new"))
        let approved: Token
        do {
            approved = try await client.send(
                TMDBAPI.request("authentication/token/validate_with_login", method: .post),
                body: LoginBody(username: username, password: password, requestToken: token.requestToken)
            )
        } catch let error as AppError {
            if case let .rejected(http, code) = error, http == 401 && code == 30 {
                throw AppError.invalidCredentials
            }
            throw error
        }
        try Task.checkCancellation()
        let session: Session = try await client.send(
            TMDBAPI.request("authentication/session/new", method: .post),
            body: TokenBody(requestToken: approved.requestToken)
        )
        return session.sessionId
    }

    func createGuest() async throws -> GuestSession {
        struct Response: Decodable, Sendable {
            let guestSessionId: String
            let expiresAt: String
        }

        let response: Response = try await client.send(TMDBAPI.request("authentication/guest_session/new"))
        let normalized = response.expiresAt.replacingOccurrences(of: " UTC", with: "Z")
            .replacingOccurrences(of: " ", with: "T")
        guard let expiry = try? Date(normalized, strategy: .iso8601),
              expiry > .now, response.guestSessionId.nonBlank != nil else {
            throw AppError.invalidResponse
        }
        return GuestSession(id: response.guestSessionId, expiresAt: expiry)
    }

    func revoke(sessionID: String) async throws {
        struct SessionBody: Encodable, Sendable { let sessionId: String }
        let _: TMDBMutation = try await client.send(
            TMDBAPI.request("authentication/session", method: .delete),
            body: SessionBody(sessionId: sessionID)
        )
    }

    func watchlist(
        _ kind: MediaKind, session: AccountSession, page: Int, language: AppLanguage
    ) async throws -> Page<CatalogItem> {
        guard kind != .person else { throw AppError.invalidResponse }
        let category = kind == .movie ? "movies" : "tv"
        let query = languageQuery(language, page: page) + [URLQueryItem(name: "sort_by", value: "created_at.desc")]
        let response: TMDBPage<TitlePayload> = try await client.send(
            TMDBAPI.request("account/\(session.profile.id)/watchlist/\(category)", query: query, sessionID: session.id)
        )
        return response.map { $0.item(kind) }
    }

    func contains(_ id: MediaID, session: AccountSession) async throws -> Bool {
        struct AccountState: Decodable, Sendable { let watchlist: Bool }
        guard id.kind != .person else { throw AppError.invalidResponse }
        let state: AccountState = try await client.send(
            TMDBAPI.request(id.path + "/account_states", sessionID: session.id)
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
            TMDBAPI.request("account/\(session.profile.id)/watchlist", method: .post, sessionID: session.id),
            body: Body(mediaType: id.kind.rawValue, mediaId: id.value, watchlist: saved)
        )
    }
}
