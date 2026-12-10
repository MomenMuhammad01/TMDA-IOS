import Foundation
import Testing
@testable import TMDA

struct WatchlistModelTests {
    @MainActor @Test func partialSyncKeepsUnknownAndReusesValidatedPages() async throws {
        let transport = RecordingTransport([
            profile,
            .init(json: #"{"page":1,"total_pages":3,"results":[{"id":7}]}"#),
            .init(status: 503, json: #"{"success":false}"#),
            .init(json: #"{"page":1,"total_pages":1,"results":[{"id":7}]}"#)
        ])
        let (session, defaults, name, _) = try makeSession(transport)
        defer { defaults.removePersistentDomain(forName: name) }
        let movie = MediaID(kind: .movie, value: 7)
        let missing = MediaID(kind: .movie, value: 8)
        let tv = MediaID(kind: .tv, value: 7)
        await session.restore()
        let watchlist = session.watchlist
        await watchlist.synchronize([.movie], language: .english, session: session)

        #expect(watchlist.membership(movie) == true)
        #expect(watchlist.membership(missing) == nil)
        #expect(watchlist.membership(tv) == nil)
        let cached = try await watchlist.page(.movie, number: 1, language: .english, session: session, refresh: false)
        #expect(cached.next == 2)
        #expect(await transport.calls.count == 3)

        await watchlist.synchronize([.movie], language: .english, session: session)
        #expect(watchlist.membership(missing) == false)
        #expect(watchlist.membership(tv) == nil)
    }

    @MainActor @Test func newerMutationSurvivesSyncWithoutExtraMembershipRequests() async throws {
        let started = AsyncStream<Void>.makeStream()
        let finish = AsyncStream<Void>.makeStream()
        let transport = RecordingTransport([
            profile,
            .init(json: #"{"page":1,"total_pages":2,"results":[{"id":7}]}"#),
            .init(json: #"{"page":2,"total_pages":2,"results":[{"id":9}]}"#) {
                started.continuation.yield()
                for await _ in finish.stream { break }
            },
            .init(json: #"{"success":true,"status_code":13}"#)
        ])
        let (session, defaults, name, _) = try makeSession(transport)
        defer { defaults.removePersistentDomain(forName: name) }
        await session.restore()

        let watchlist = session.watchlist
        let movie = MediaID(kind: .movie, value: 7)
        let sync = Task { await watchlist.synchronize([.movie], language: .english, session: session) }
        for await _ in started.stream { break }
        #expect(watchlist.membership(movie) == true)
        try await watchlist.changeSaved(id: movie, remove: true, session: session)
        #expect(watchlist.membership(movie) == false)
        finish.continuation.yield()
        await sync.value

        #expect(watchlist.membership(movie) == false)
        #expect(watchlist.membership(MediaID(kind: .movie, value: 8)) == nil)
        #expect(await transport.calls.compactMap { $0.url?.lastPathComponent } == [
            "account", "movies", "movies", "watchlist"
        ])
    }

    @MainActor @Test func logoutCancelsSyncAndNewSessionCannotObserveOldMembership() async throws {
        let started = AsyncStream<Void>.makeStream()
        let cancelled = AsyncStream<Void>.makeStream()
        let transport = RecordingTransport([
            profile,
            .init(json: #"{"page":1,"total_pages":2,"results":[{"id":7}]}"#),
            .init(json: #"{"page":2,"total_pages":2,"results":[{"id":8}]}"#) {
                started.continuation.yield()
                do { try await Task.sleep(for: .seconds(60)) }
                catch {
                    cancelled.continuation.yield()
                    throw error
                }
            },
            .init(json: #"{"id":42,"username":"second-tester"}"#),
            .init(json: #"{"page":1,"total_pages":1,"results":[{"id":10}]}"#)
        ])
        let (session, defaults, name, vault) = try makeSession(transport)
        defer { defaults.removePersistentDomain(forName: name) }
        await session.restore()

        let watchlist = session.watchlist
        let movie = MediaID(kind: .movie, value: 7)
        let sync = Task { await watchlist.synchronize([.movie], language: .english, session: session) }
        for await _ in started.stream { break }
        let oldScope = watchlist.scope
        #expect(watchlist.membership(movie) == true)
        await session.signOut(localOnly: true)
        for await _ in cancelled.stream { break }
        await sync.value
        #expect(watchlist.membership(movie) == nil)

        try vault.store("second-session")
        await session.restore()
        await watchlist.synchronize([.movie], language: .english, session: session)
        #expect(session.account?.profile.id == 42)
        #expect(watchlist.scope != oldScope)
        #expect(watchlist.membership(movie) == false)
    }

    private var profile: RecordingTransport.Response {
        .init(json: #"{"id":1,"username":"first-tester"}"#)
    }

    @MainActor
    private func makeSession(_ transport: RecordingTransport) throws -> (SessionModel, UserDefaults, String, TestVault) {
        let name = "TMDA.Unit.Watchlist.\(UUID())"
        let defaults = try #require(UserDefaults(suiteName: name))
        let vault = TestVault(initialValue: "first-session")
        return (transport.makeSessionModel(vault: vault, defaults: defaults), defaults, name, vault)
    }
}
