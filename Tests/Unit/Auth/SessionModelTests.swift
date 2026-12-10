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
        let model = SessionModel(repository: transport.makeAccountRepository(vault: TestVault()), defaults: defaults)

        await model.continueAsGuest()
        if case .guest = model.phase {} else { Issue.record("Guest browsing is blocked") }
        #expect(model.guestError != nil)
        #expect(defaults.bool(forKey: "tmda.continuesAsGuest"))
        await model.refreshGuestIfNeeded()
        #expect(model.guestError == nil)
        await model.refreshGuestIfNeeded()
        #expect(await transport.calls.count == 2)
    }

    @MainActor @Test func failedAccountRestorationClearsAnInvalidSessionAndPrivateState() async throws {
        let transport = RecordingTransport([
            .init(status: 401, json: #"{"success":false,"status_code":17}"#)
        ])
        let name = "TMDA.Unit." + UUID().uuidString
        let defaults = try #require(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        let vault = TestVault(initialValue: "expired-fixture")
        let model = SessionModel(repository: transport.makeAccountRepository(vault: vault), defaults: defaults)

        await model.restore()
        if case .guest = model.phase {} else { Issue.record("Expected guest after invalidation") }
        #expect(model.account == nil)
        #expect(model.watchlist.membership(MediaID(kind: .movie, value: 7)) == nil)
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
        let session = SessionModel(repository: transport.makeAccountRepository(vault: vault), defaults: defaults)
        let id = MediaID(kind: .movie, value: 7)

        await session.restore()
        try await session.watchlist.loadMembership(id, session: session)
        #expect(session.watchlist.membership(id) == true)
        let previousRevision = session.watchlist.session

        await #expect(throws: AppError.rejected(http: 401, code: 17)) {
            try await session.watchlist.page(.movie, number: 1, language: .english, session: session, refresh: true)
        }

        if case .guest = session.phase {} else { Issue.record("Expected guest after invalidation") }
        #expect(session.watchlist.membership(id) == nil)
        #expect(session.watchlist.session != previousRevision)
        #expect(vault.read() == nil)
    }
}
