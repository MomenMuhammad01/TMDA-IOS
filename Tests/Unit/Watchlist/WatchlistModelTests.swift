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
        try await watchlist.setSaved(false, id: movie, session: session)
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

    @MainActor @Test func addingUnknownMembershipOnlySendsAnExplicitSave() async throws {
        let transport = RecordingTransport([profile, .init(json: #"{"success":true,"status_code":12}"#)])
        let (session, defaults, name, _) = try makeSession(transport)
        defer { defaults.removePersistentDomain(forName: name) }
        await session.restore()
        let id = MediaID(kind: .movie, value: 7)
        let watchlist = session.watchlist

        #expect(watchlist.membership(id) == nil)
        try await watchlist.setSaved(true, id: id, session: session)
        #expect(watchlist.membership(id) == true)
        let calls = await transport.calls
        #expect(calls.map(\.httpMethod) == ["GET", "POST"])
        #expect(calls.compactMap { $0.url?.lastPathComponent } == ["account", "watchlist"])
        let data = try #require(calls.last?.httpBody)
        let body = try JSONSerialization.jsonObject(with: data) as? [String: Any]
        #expect(body?["watchlist"] as? Bool == true)
    }

    @MainActor @Test func partialRefreshInvalidatesOldPositivesAndNegativesAndFullRefreshReconciles() async throws {
        let transport = RecordingTransport([
            profile,
            .init(json: #"{"page":1,"total_pages":1,"results":[{"id":7},{"id":8}]}"#),
            .init(json: #"{"page":1,"total_pages":2,"results":[{"id":9}]}"#),
            .init(status: 503, json: #"{"success":false}"#),
            .init(json: #"{"page":1,"total_pages":1,"results":[{"id":9}]}"#)
        ])
        let (session, defaults, name, _) = try makeSession(transport)
        defer { defaults.removePersistentDomain(forName: name) }
        await session.restore()
        let watchlist = session.watchlist
        let removedElsewhere = MediaID(kind: .movie, value: 7)
        let previouslyAbsent = MediaID(kind: .movie, value: 10)
        let addedElsewhere = MediaID(kind: .movie, value: 9)

        await watchlist.synchronize([.movie], language: .english, session: session)
        #expect(watchlist.membership(removedElsewhere) == true)
        #expect(watchlist.membership(previouslyAbsent) == false)

        await watchlist.synchronize([.movie], language: .english, session: session)
        #expect(watchlist.membership(removedElsewhere) == nil)
        #expect(watchlist.membership(previouslyAbsent) == nil)
        #expect(watchlist.membership(addedElsewhere) == true)

        // A library pull-to-refresh must skip its cached page and reconcile a complete first page.
        _ = try await watchlist.page(.movie, number: 1, language: .english, session: session, refresh: true)
        #expect(watchlist.membership(removedElsewhere) == false)
        #expect(watchlist.membership(addedElsewhere) == true)
        #expect(await transport.calls.count == 5)
    }

    @MainActor @Test func removingFromAFullyLoadedListKeepsOtherRowsWithoutANetworkReload() async throws {
        let transport = RecordingTransport([
            profile,
            .init(json: #"{"page":1,"total_pages":1,"results":[{"id":7},{"id":9}]}"#),
            .init(json: #"{"success":true,"status_code":13}"#)
        ])
        let (session, defaults, name, _) = try makeSession(transport)
        defer { defaults.removePersistentDomain(forName: name) }
        await session.restore()
        let watchlist = session.watchlist
        watchlist.prepareLists(language: .english)
        await watchlist.loadList(.movie, language: .english, session: session)
        let list = watchlist.list(.movie)
        let originalGeneration = list.generation
        let removed = MediaID(kind: .movie, value: 7)

        try await watchlist.setSaved(false, id: removed, session: session)
        await watchlist.loadList(.movie, language: .english, session: session)

        #expect(list.items.map(\.id.value) == [9])
        #expect(list.next == nil && list.generation == originalGeneration)
        #expect(await transport.calls.count == 3)
    }

    @MainActor @Test func mutationCancelsAnObsoleteLibraryPageAndReloadsOnlyTheFirstPage() async throws {
        let started = AsyncStream<Void>.makeStream()
        let cancelled = AsyncStream<Void>.makeStream()
        let transport = RecordingTransport([
            profile,
            .init(json: #"{"page":1,"total_pages":2,"results":[{"id":7}]}"#),
            .init(json: #"{"page":2,"total_pages":2,"results":[{"id":7},{"id":9}]}"#) {
                started.continuation.yield()
                do { try await Task.sleep(for: .seconds(60)) }
                catch {
                    cancelled.continuation.yield()
                    throw error
                }
            },
            .init(json: #"{"success":true,"status_code":13}"#),
            .init(json: #"{"page":1,"total_pages":1,"results":[{"id":9}]}"#)
        ])
        let (session, defaults, name, _) = try makeSession(transport)
        defer { defaults.removePersistentDomain(forName: name) }
        await session.restore()
        let watchlist = session.watchlist
        watchlist.prepareLists(language: .english)
        await watchlist.loadList(.movie, language: .english, session: session)
        let list = watchlist.list(.movie)
        let removed = MediaID(kind: .movie, value: 7)
        let load = Task {
            await list.loadNext {
                try await watchlist.page(.movie, number: $0, language: .english, session: session, refresh: false)
            }
        }
        for await _ in started.stream { break }

        try await watchlist.setSaved(false, id: removed, session: session)
        for await _ in cancelled.stream { break }
        await load.value
        await watchlist.loadList(.movie, language: .english, session: session)

        #expect(list.items.map(\.id.value) == [9])
        #expect(list.next == nil && watchlist.membership(removed) == false)
        #expect(await transport.calls.map { $0.url?.query?.contains("page=2") ?? false } == [false, false, true, false, false])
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
