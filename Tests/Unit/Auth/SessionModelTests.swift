import Foundation
import Testing
@testable import TMDA

struct SessionModelTests {
    @MainActor @Test func guestCanBrowseAndRetryWithoutAGuestToken() async throws {
        let transport = RecordingTransport([
            .init(status: 503, json: #"{"success":false}"#),
            .init(json: #"{"success":true,"guest_session_id":"guest-fixture","expires_at":"2100-01-01 10:00:00 UTC"}"#)
        ])
        let name = "TMDA.Unit." + UUID().uuidString
        let defaults = try #require(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        let model = transport.makeSessionModel(defaults: defaults)

        await model.continueAsGuest()
        if case .guest = model.phase {} else { Issue.record("Guest browsing is blocked") }
        #expect(model.guestError != nil)
        #expect(defaults.bool(forKey: "tmda.continuesAsGuest"))
        await model.refreshGuestIfNeeded()
        #expect(model.guestError == nil)
        await model.refreshGuestIfNeeded()
        #expect(await transport.calls.count == 2)
    }

    @MainActor @Test func failedAccountRestorationClearsAnInvalidSession() async throws {
        let transport = RecordingTransport([
            .init(status: 401, json: #"{"success":false,"status_code":17}"#)
        ])
        let name = "TMDA.Unit." + UUID().uuidString
        let defaults = try #require(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        let vault = TestVault(initialValue: "expired-fixture")
        let model = transport.makeSessionModel(vault: vault, defaults: defaults)

        await model.restore()
        if case .guest = model.phase {} else { Issue.record("Expected guest after invalidation") }
        #expect(model.account == nil)
        #expect(vault.read() == nil)
        #expect(model.error == AppError.rejected(http: 401, code: 17).messageKey)
    }

    @MainActor @Test func expiredSessionClearsLoadedWatchlistMembership() async throws {
        let transport = RecordingTransport([
            .init(json: #"{"id":213,"username":"tester"}"#),
            .init(json: #"{"watchlist":true}"#),
            .init(status: 401, json: #"{"success":false,"status_code":17}"#)
        ])
        let name = "TMDA.Unit." + UUID().uuidString
        let defaults = try #require(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        let vault = TestVault(initialValue: "expired-fixture")
        let session = transport.makeSessionModel(vault: vault, defaults: defaults)
        let id = MediaID(kind: .movie, value: 7)

        let watchlist = WatchlistModel(repository: TMDBWatchlistRepository(client: transport.makeClient()), session: session)
        await session.restore()
        try await watchlist.loadMembership(id)
        #expect(watchlist.isSaved(id))

        await watchlist.loadList(.movie, language: .english)

        if case .guest = session.phase {} else { Issue.record("Expected guest after invalidation") }
        #expect(!watchlist.isSaved(id))
        #expect(!watchlist.isListActive(language: .english))
        #expect(vault.read() == nil)
    }
}
