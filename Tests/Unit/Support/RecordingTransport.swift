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
    func makeAccountRepository(vault: any SessionVault = TestVault()) -> TMDBAccountRepository {
        TMDBAccountRepository(remote: TMDBAccountRemoteDataSource(client: makeClient()), vault: vault)
    }
}
