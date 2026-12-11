import Foundation
import Testing
@testable import TMDA

struct AuthRepositoryTests {
    @MainActor @Test func nativeAuthenticationUsesJSONAndCorrectMethods() async throws {
        let privateTransport = RecordingTransport([
            .init(json: #"{"success":true,"request_token":"test-request"}"#),
            .init(json: #"{"success":true,"request_token":"test-approved"}"#),
            .init(json: #"{"success":true,"session_id":"test-session"}"#),
            .init(json: #"{"id":213,"username":"tester"}"#),
            .init(json: #"{"success":true}"#),
            .init(json: #"{"success":true}"#)
        ])
        let publicTransport = RecordingTransport([])
        let client = APIConfiguration.makeClient(token: "test-token", publicTransport: publicTransport, privateTransport: privateTransport)
        let vault = TestVault()
        let repository = TMDBAuthRepository(
            client: client,
            accounts: TMDBAccountRepository(client: client),
            vault: vault
        )
        let watchlists = TMDBWatchlistRepository(client: client)

        let session = try await repository.signIn(username: "tester", password: "fixture & +")
        #expect(try repository.storedSessionID() == session.id)
        try await watchlists.setWatchlist(false, id: MediaID(kind: .tv, value: 99), session: session)
        try await repository.signOut(activeSessionID: nil, localOnly: false)
        #expect(try repository.storedSessionID() == nil)
        let calls = await privateTransport.calls

        #expect(calls.map(\.httpMethod) == ["GET", "POST", "POST", "GET", "POST", "DELETE"])
        #expect(calls.compactMap { $0.url?.path } == [
            "/3/authentication/token/new", "/3/authentication/token/validate_with_login",
            "/3/authentication/session/new", "/3/account", "/3/account/213/watchlist", "/3/authentication/session"
        ])
        #expect(calls[1].url?.query() == nil)
        #expect(calls[1].value(forHTTPHeaderField: "Content-Type") == "application/json")
        #expect(try body(calls[1])["password"] as? String == "fixture & +")
        #expect(try body(calls[2])["request_token"] as? String == "test-approved")
        #expect(try body(calls[4])["media_type"] as? String == "tv")
        #expect(try body(calls[4])["media_id"] as? Int == 99)
        #expect(try body(calls[4])["watchlist"] as? Bool == false)
        #expect(try body(calls[5])["session_id"] as? String == "test-session")
        #expect(await publicTransport.calls.isEmpty)
        #expect(calls.allSatisfy { $0.cachePolicy == .reloadIgnoringLocalCacheData })
    }

    @MainActor @Test func loginRejectionStopsSessionCreation() async {
        let transport = RecordingTransport([
            .init(json: #"{"success":true,"request_token":"test-request"}"#),
            .init(status: 401, json: #"{"success":false,"status_code":30}"#)
        ])
        let repository = transport.makeAuthRepository()
        await #expect(throws: AppError.invalidCredentials) {
            try await repository.signIn(username: "tester", password: "wrong")
        }
        #expect(await transport.calls.count == 2)
    }

    @MainActor @Test func signInRevokesRemoteSessionWhenLocalStorageFails() async throws {
        let transport = RecordingTransport([
            .init(json: #"{"success":true,"request_token":"test-request"}"#),
            .init(json: #"{"success":true,"request_token":"test-approved"}"#),
            .init(json: #"{"success":true,"session_id":"new-session"}"#),
            .init(json: #"{"id":213,"username":"tester"}"#),
            .init(json: #"{"success":true}"#)
        ])
        let repository = transport.makeAuthRepository(vault: TestVault(rejectsWrites: true))

        await #expect(throws: AppError.storage) {
            try await repository.signIn(username: "tester", password: "fixture")
        }

        #expect(try repository.storedSessionID() == nil)
        let lastRequest = try #require(await transport.calls.last)
        #expect(lastRequest.httpMethod == "DELETE")
        #expect(lastRequest.url?.path == "/3/authentication/session")
        #expect(try body(lastRequest)["session_id"] as? String == "new-session")
    }

    @MainActor @Test func guestExpiryDecodesTMDBTimestamp() async throws {
        let transport = RecordingTransport([
            .init(json: #"{"success":true,"guest_session_id":"guest-fixture","expires_at":"2100-01-01 10:00:00 UTC"}"#)
        ])
        let repository = transport.makeAuthRepository()
        let guest = try await repository.createGuest()

        #expect(guest.id == "guest-fixture")
        #expect(guest.expiresAt == (try? Date.ISO8601FormatStyle().parse("2100-01-01T10:00:00Z")))
        #expect(await transport.calls.first?.url?.path == "/3/authentication/guest_session/new")
    }

    @MainActor @Test func apiFailureAndRateLimitHaveDistinctErrors() async throws {
        let transport = RecordingTransport([
            .init(json: #"{"success":false,"status_code":34}"#),
            .init(status: 429, json: #"{"success":false,"status_code":25}"#)
        ])
        let vault = TestVault(initialValue: "id")
        let repository = transport.makeAuthRepository(vault: vault)
        await #expect(throws: AppError.rejected(http: 200, code: 34)) {
            try await repository.signOut(activeSessionID: nil, localOnly: false)
        }
        await #expect(throws: AppError.rateLimited) {
            try await repository.signOut(activeSessionID: nil, localOnly: false)
        }
        #expect(try repository.storedSessionID() == "id")
    }

    private func body(_ request: URLRequest) throws -> [String: Any] {
        let data = try #require(request.httpBody)
        return try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
    }
}
