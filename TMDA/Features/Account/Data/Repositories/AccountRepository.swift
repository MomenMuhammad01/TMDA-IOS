protocol AccountRepository: Sendable {
    @MainActor func storedSessionID() throws -> String?
    @MainActor func signIn(username: String, password: String) async throws -> AccountSession
    @MainActor func signOut(activeSessionID: String?, localOnly: Bool) async throws
    @MainActor func clearStoredSession() throws
    func createGuest() async throws -> GuestSession
    func profile(sessionID: String) async throws -> AccountProfile
    func watchlist(_ kind: MediaKind, session: AccountSession, page: Int, language: AppLanguage) async throws -> Page<CatalogItem>
    func contains(_ id: MediaID, session: AccountSession) async throws -> Bool
    func setWatchlist(_ saved: Bool, id: MediaID, session: AccountSession) async throws
}
