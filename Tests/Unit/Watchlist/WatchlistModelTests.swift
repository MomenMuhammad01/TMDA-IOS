import Foundation
import Testing
@testable import TMDA

struct WatchlistModelTests {
    @MainActor @Test func preloadsRecentMovieAndTVSavesWithoutPerTitleRequests() async throws {
        let transport = RecordingTransport([
            profile,
            .init(json: #"{"page":1,"total_pages":2,"results":[{"id":7}]}"#),
            .init(json: #"{"page":2,"total_pages":2,"results":[{"id":8}]}"#),
            .init(json: #"{"page":1,"total_pages":1,"results":[{"id":9}]}"#)
        ])
        let (session, watchlist, defaults, name, _) = try makeModels(transport)
        defer { defaults.removePersistentDomain(forName: name) }
        await session.restore()
        await watchlist.refreshMembership(language: .english)

        #expect(watchlist.isSaved(MediaID(kind: .movie, value: 7)))
        #expect(watchlist.isSaved(MediaID(kind: .movie, value: 8)))
        #expect(watchlist.isSaved(MediaID(kind: .tv, value: 9)))
        #expect(!watchlist.isSaved(MediaID(kind: .tv, value: 7)))
        #expect(await transport.calls.compactMap { $0.url?.lastPathComponent } == ["account", "movies", "movies", "tv"])
    }

    @MainActor @Test func saveAndRemoveSendExplicitValuesAndOnlySuccessfulWritesChangeMembership() async throws {
        let transport = RecordingTransport([
            profile,
            .init(json: #"{"success":true,"status_code":12}"#),
            .init(status: 503, json: #"{"success":false}"#),
            .init(json: #"{"success":true,"status_code":13}"#)
        ])
        let (session, watchlist, defaults, name, _) = try makeModels(transport)
        defer { defaults.removePersistentDomain(forName: name) }
        await session.restore()
        let id = MediaID(kind: .movie, value: 7)

        #expect(try await watchlist.save(id))
        #expect(watchlist.isSaved(id))
        await #expect(throws: AppError.unavailable) { try await watchlist.remove(id) }
        #expect(watchlist.isSaved(id))
        #expect(try await watchlist.remove(id))
        #expect(!watchlist.isSaved(id))

        let calls = await transport.calls
        #expect(calls.map(\.httpMethod) == ["GET", "POST", "POST", "POST"])
        let saved = try calls.dropFirst().map { request in
            let body = try #require(request.httpBody)
            let json = try JSONSerialization.jsonObject(with: body) as? [String: Any]
            return json?["watchlist"] as? Bool
        }
        #expect(saved == [true, false, false])
    }

    @MainActor @Test func newerRemovalSurvivesAnOlderMembershipRead() async throws {
        let started = AsyncStream<Void>.makeStream()
        let finish = AsyncStream<Void>.makeStream()
        let transport = RecordingTransport([
            profile,
            .init(json: #"{"page":1,"total_pages":1,"results":[{"id":7}]}"#) {
                started.continuation.yield()
                for await _ in finish.stream { break }
            },
            .init(json: #"{"success":true,"status_code":13}"#),
            .init(json: #"{"page":1,"total_pages":1,"results":[]}"#)
        ])
        let (session, watchlist, defaults, name, _) = try makeModels(transport)
        defer { defaults.removePersistentDomain(forName: name) }
        await session.restore()
        let id = MediaID(kind: .movie, value: 7)
        let preload = Task { await watchlist.refreshMembership(language: .english) }
        for await _ in started.stream { break }

        #expect(try await watchlist.remove(id))
        finish.continuation.yield()
        await preload.value

        #expect(!watchlist.isSaved(id))
    }

    @MainActor @Test func aNewAccountCannotSeeAnOldAccountsLateResponse() async throws {
        let started = AsyncStream<Void>.makeStream()
        let finish = AsyncStream<Void>.makeStream()
        let transport = RecordingTransport([
            profile,
            .init(json: #"{"page":1,"total_pages":1,"results":[{"id":7}]}"#) {
                started.continuation.yield()
                for await _ in finish.stream { break }
            },
            .init(json: #"{"id":42,"username":"second-tester"}"#),
            .init(json: #"{"page":1,"total_pages":1,"results":[{"id":9}]}"#)
        ])
        let (session, watchlist, defaults, name, vault) = try makeModels(transport)
        defer { defaults.removePersistentDomain(forName: name) }
        await session.restore()
        let oldRequest = Task { await watchlist.loadList(.movie, language: .english) }
        for await _ in started.stream { break }

        await session.signOut(localOnly: true)
        #expect(!watchlist.isListActive(language: .english))
        try vault.store("second-session")
        await session.restore()
        await watchlist.loadList(.movie, language: .english)
        finish.continuation.yield()
        await oldRequest.value

        #expect(!watchlist.isSaved(MediaID(kind: .movie, value: 7)))
        #expect(watchlist.list(.movie).items.map(\.id.value) == [9])
    }

    @MainActor @Test func removalReloadsPageOneAndPaginationContinuesFromNewRows() async throws {
        let started = AsyncStream<Void>.makeStream()
        let cancelled = AsyncStream<Void>.makeStream()
        let transport = RecordingTransport([
            profile,
            .init(json: #"{"page":1,"total_pages":2,"results":[{"id":7}]}"#),
            .init(json: #"{"page":2,"total_pages":2,"results":[{"id":9}]}"#) {
                started.continuation.yield()
                do { try await Task.sleep(for: .seconds(60)) }
                catch {
                    cancelled.continuation.yield()
                    throw error
                }
            },
            .init(json: #"{"success":true,"status_code":13}"#),
            .init(json: #"{"page":1,"total_pages":2,"results":[{"id":9}]}"#),
            .init(json: #"{"page":2,"total_pages":2,"results":[{"id":10}]}"#)
        ])
        let (session, watchlist, defaults, name, _) = try makeModels(transport)
        defer { defaults.removePersistentDomain(forName: name) }
        await session.restore()
        await watchlist.loadList(.movie, language: .english)
        let list = watchlist.list(.movie)
        let load = Task { await list.loadNext() }
        for await _ in started.stream { break }

        #expect(try await watchlist.remove(MediaID(kind: .movie, value: 7)))
        for await _ in cancelled.stream { break }
        await load.value
        #expect(list.items.map(\.id.value) == [9])
        await list.loadNext()
        #expect(list.items.map(\.id.value) == [9, 10])
        #expect(list.next == nil)
    }

    @MainActor @Test func pullToRefreshReplacesTheLibraryAndDropsOldMembership() async throws {
        let transport = RecordingTransport([
            profile,
            .init(json: #"{"page":1,"total_pages":1,"results":[{"id":7}]}"#),
            .init(json: #"{"page":1,"total_pages":1,"results":[{"id":9}]}"#)
        ])
        let (session, watchlist, defaults, name, _) = try makeModels(transport)
        defer { defaults.removePersistentDomain(forName: name) }
        await session.restore()
        await watchlist.loadList(.movie, language: .english)
        #expect(watchlist.isSaved(MediaID(kind: .movie, value: 7)))

        await watchlist.loadList(.movie, language: .english, refresh: true)
        #expect(!watchlist.isSaved(MediaID(kind: .movie, value: 7)))
        #expect(watchlist.isSaved(MediaID(kind: .movie, value: 9)))
        #expect(watchlist.list(.movie).items.map(\.id.value) == [9])
    }

    private var profile: RecordingTransport.Response {
        .init(json: #"{"id":1,"username":"first-tester"}"#)
    }

    @MainActor
    private func makeModels(
        _ transport: RecordingTransport
    ) throws -> (SessionModel, WatchlistModel, UserDefaults, String, TestVault) {
        let name = "TMDA.Unit.Watchlist.\(UUID())"
        let defaults = try #require(UserDefaults(suiteName: name))
        let vault = TestVault(initialValue: "first-session")
        let session = transport.makeSessionModel(vault: vault, defaults: defaults)
        let watchlist = WatchlistModel(repository: TMDBWatchlistRepository(client: transport.makeClient()), session: session)
        return (session, watchlist, defaults, name, vault)
    }
}
