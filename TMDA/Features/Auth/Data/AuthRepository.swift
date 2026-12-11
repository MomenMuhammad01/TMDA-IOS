import Foundation

protocol AuthRepository: Sendable {
    @MainActor func storedSessionID() throws -> String?
    @MainActor func signIn(username: String, password: String) async throws -> AccountSession
    @MainActor func signOut(activeSessionID: String?, localOnly: Bool) async throws
    @MainActor func clearStoredSession() throws
    func createGuest() async throws -> GuestSession
}

struct TMDBAuthRepository: AuthRepository {
    let client: HTTPClient
    let accounts: any AccountRepository
    let vault: any SessionVault

    @MainActor
    func storedSessionID() throws -> String? {
        try vault.read()
    }

    @MainActor
    func signIn(username: String, password: String) async throws -> AccountSession {
        let id = try await createRegisteredSession(username: username, password: password)
        do {
            let profile = try await accounts.profile(sessionID: id)
            try Task.checkCancellation()
            try vault.store(id)
            return AccountSession(id: id, profile: profile)
        } catch {
            // Rollback needs to run even if the task that started sign-in was cancelled.
            await Task { try? await revoke(sessionID: id) }.value
            throw error
        }
    }

    @MainActor
    func signOut(activeSessionID: String?, localOnly: Bool) async throws {
        let storedID = try vault.read()
        if let id = activeSessionID ?? storedID, !localOnly {
            do {
                try await revoke(sessionID: id)
            } catch let error as AppError where error.sessionInvalid {
                // The remote session has already ended.
            }
        }
        try vault.remove()
    }

    @MainActor
    func clearStoredSession() throws {
        try vault.remove()
    }

    func createGuest() async throws -> GuestSession {
        struct Response: Decodable, Sendable {
            let guestSessionId: String
            let expiresAt: String
        }

        let response: Response = try await client.send(APIConfiguration.request("authentication/guest_session/new"))
        let normalized = response.expiresAt.replacingOccurrences(of: " UTC", with: "Z")
            .replacingOccurrences(of: " ", with: "T")
        guard let expiry = try? Date(normalized, strategy: .iso8601),
              expiry > .now, response.guestSessionId.nonBlank != nil else {
            throw AppError.invalidResponse
        }
        return GuestSession(id: response.guestSessionId, expiresAt: expiry)
    }

    private func createRegisteredSession(username: String, password: String) async throws -> String {
        struct Token: Decodable, Sendable { let requestToken: String }
        struct LoginBody: Encodable, Sendable {
            let username: String
            let password: String
            let requestToken: String
        }
        struct TokenBody: Encodable, Sendable { let requestToken: String }
        struct Session: Decodable, Sendable { let sessionId: String }

        let token: Token = try await client.send(APIConfiguration.request("authentication/token/new"))
        let approved: Token
        do {
            approved = try await client.send(
                APIConfiguration.request("authentication/token/validate_with_login", method: .post),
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
            APIConfiguration.request("authentication/session/new", method: .post),
            body: TokenBody(requestToken: approved.requestToken)
        )
        return session.sessionId
    }

    private func revoke(sessionID: String) async throws {
        struct SessionBody: Encodable, Sendable { let sessionId: String }
        let _: TMDBMutation = try await client.send(
            APIConfiguration.request("authentication/session", method: .delete),
            body: SessionBody(sessionId: sessionID)
        )
    }
}
