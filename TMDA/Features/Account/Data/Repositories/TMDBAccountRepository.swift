struct TMDBAccountRepository: AccountRepository {
    let remote: TMDBAccountRemoteDataSource
    let vault: any SessionVault

    @MainActor
    func storedSessionID() throws -> String? {
        try vault.read()
    }

    @MainActor
    func signIn(username: String, password: String) async throws -> AccountSession {
        let id = try await remote.signIn(username: username, password: password)
        do {
            let profile = try await profile(sessionID: id)
            try Task.checkCancellation()
            try vault.store(id)
            return AccountSession(id: id, profile: profile)
        } catch {
            // Rollback needs to run even if the task that started sign-in was cancelled.
            await Task { try? await remote.revoke(sessionID: id) }.value
            throw error
        }
    }

    @MainActor
    func signOut(activeSessionID: String?, localOnly: Bool) async throws {
        let storedID = try vault.read()
        if let id = activeSessionID ?? storedID, !localOnly {
            do {
                try await remote.revoke(sessionID: id)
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
        try await remote.createGuest()
    }

    func profile(sessionID: String) async throws -> AccountProfile {
        let profile = try await remote.profile(sessionID: sessionID)
        guard profile.id > 0, profile.username.nonBlank != nil else { throw AppError.invalidResponse }
        return profile
    }

    func watchlist(_ kind: MediaKind, session: AccountSession, page: Int, language: AppLanguage) async throws -> Page<CatalogItem> {
        try await remote.watchlist(kind, session: session, page: page, language: language)
    }

    func contains(_ id: MediaID, session: AccountSession) async throws -> Bool {
        try await remote.contains(id, session: session)
    }

    func setWatchlist(_ saved: Bool, id: MediaID, session: AccountSession) async throws {
        try await remote.setWatchlist(saved, id: id, session: session)
    }
}
