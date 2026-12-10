import Foundation
@testable import TMDA

actor RecordingTransport: AppTransport {
    struct Response: Sendable {
        var status = 200
        let json: String
        var beforeReturning: (@Sendable () async throws -> Void)?
    }

    private var responses: [Response]
    private(set) var calls: [URLRequest] = []

    init(_ responses: [Response]) { self.responses = responses }

    func send(_ request: URLRequest) async throws -> (Data, HTTPURLResponse) {
        calls.append(request)
        guard let url = request.url, !responses.isEmpty else { throw AppError.invalidResponse }
        let fixture = responses.removeFirst()
        try await fixture.beforeReturning?()
        let response = HTTPURLResponse(url: url, statusCode: fixture.status, httpVersion: nil, headerFields: nil)!
        return (Data(fixture.json.utf8), response)
    }

    nonisolated func makeClient() -> AppClient {
        TMDBAPI.makeClient(token: "test-token", publicTransport: self, privateTransport: self)
    }

    @MainActor
    func makeAuthRepository(vault: any SessionVault = TestVault()) -> TMDBAuthRepository {
        let client = makeClient()
        return TMDBAuthRepository(
            client: client,
            accounts: TMDBAccountRepository(client: client),
            vault: vault
        )
    }

    @MainActor
    func makeSessionModel(vault: any SessionVault = TestVault(), defaults: UserDefaults) -> SessionModel {
        let client = makeClient()
        return SessionModel(
            authentication: makeAuthRepository(vault: vault),
            accounts: TMDBAccountRepository(client: client),
            watchlists: TMDBWatchlistRepository(client: client),
            defaults: defaults
        )
    }
}
