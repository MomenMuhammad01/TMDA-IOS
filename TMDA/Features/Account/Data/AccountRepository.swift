protocol AccountRepository: Sendable {
    func profile(sessionID: String) async throws -> AccountProfile
}

struct TMDBAccountRepository: AccountRepository {
    let client: AppClient

    func profile(sessionID: String) async throws -> AccountProfile {
        let profile: AccountProfile = try await client.send(TMDBAPI.request("account", sessionID: sessionID))
        guard profile.id > 0, profile.username.nonBlank != nil else { throw AppError.invalidResponse }
        return profile
    }
}
