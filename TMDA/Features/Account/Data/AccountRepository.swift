protocol AccountRepository: Sendable {
    func profile(sessionID: String) async throws -> AccountProfile
}

struct TMDBAccountRepository: AccountRepository {
    let client: HTTPClient

    func profile(sessionID: String) async throws -> AccountProfile {
        let profile: AccountProfile = try await client.send(APIConfiguration.request("account", sessionID: sessionID))
        guard profile.id > 0, profile.username.nonBlank != nil else { throw AppError.invalidResponse }
        return profile
    }
}
