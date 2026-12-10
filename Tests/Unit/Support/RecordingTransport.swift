import Foundation
@testable import TMDA

actor RecordingTransport: AppTransport {
    struct Response: Sendable {
        var status = 200
        let json: String
    }

    private var responses: [Response]
    private(set) var calls: [URLRequest] = []

    init(_ responses: [Response]) { self.responses = responses }

    func send(_ request: URLRequest) throws -> (Data, HTTPURLResponse) {
        calls.append(request)
        guard let url = request.url, !responses.isEmpty else { throw AppError.invalidResponse }
        let fixture = responses.removeFirst()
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
