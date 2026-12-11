import Testing
@testable import TMDA

struct ScreenLifecycleTests {
    @MainActor @Test func detailsResumeAfterCancellationAndKeepSuccessfulState() async {
        let started = AsyncStream<Void>.makeStream()
        var calls: [AppLanguage] = []
        let model = DetailModel<Int> { language in
            calls.append(language)
            if calls.count == 1 {
                started.continuation.yield()
                try await Task.sleep(for: .seconds(60))
            }
            return language == .english ? 1 : 2
        }
        let request = Task { await model.load(.english) }
        for await _ in started.stream { break }
        request.cancel()
        await request.value
        await model.load(.english)
        await model.load(.english)
        #expect(calls == [.english, .english])
        if case .loaded(let value) = model.state {
            #expect(value == 1)
        } else {
            Issue.record("Details did not recover")
        }
        await model.load(.arabic)
        if case .loaded(let value) = model.state {
            #expect(value == 2)
        } else {
            Issue.record("Language change did not reload")
        }
    }

    @Test func featuredAdvancementWrapsAndRespectsLifecycleAndInteraction() {
        let first = MediaID(kind: .movie, value: 1)
        let last = MediaID(kind: .movie, value: 2)
        let ids = [first, last]
        #expect(FeaturedPlayback(ids: ids, selection: nil, visible: true, idle: true, allowsMotion: true).next == last)
        #expect(FeaturedPlayback(ids: ids, selection: last, visible: true, idle: true, allowsMotion: true).next == first)
        #expect(FeaturedPlayback(ids: ids, selection: last, visible: false, idle: true, allowsMotion: true).next == nil)
        #expect(FeaturedPlayback(ids: ids, selection: last, visible: true, idle: false, allowsMotion: true).next == nil)
        #expect(FeaturedPlayback(ids: ids, selection: last, visible: true, idle: true, allowsMotion: false).next == nil)
        #expect(FeaturedPlayback(ids: [first], selection: first, visible: true, idle: true, allowsMotion: true).next == nil)
    }
}

extension ScreenLifecycleTests {
    @MainActor @Test func interruptedBrowseOnlyRecoversUnfinishedShelves() async {
        let started = AsyncStream<Void>.makeStream()
        let upcoming = RecordingTransport([
            .init(json: #"{"page":1,"total_pages":2,"results":[{"id":1}]}"#)
        ])
        let popular = RecordingTransport([
            .init(json: #"{"page":1,"total_pages":2,"results":[{"id":2}]}"#) {
                started.continuation.yield()
                try await Task.sleep(for: .seconds(60))
            },
            .init(json: #"{"page":1,"total_pages":2,"results":[{"id":3}]}"#)
        ])
        let upcomingRepository = TMDBMovieRepository(client: upcoming.makeClient())
        let popularRepository = TMDBMovieRepository(client: popular.makeClient())
        let model = BrowseModel(shelves: [MovieShelf.upcoming, .popularMovies]) { shelf, language, refresh in
            let repository = shelf == .upcoming ? upcomingRepository : popularRepository
            return try await repository.shelf(shelf, page: 1, language: language, refresh: refresh)
        }
        let pending = Task { await model.load(.english) }
        for await _ in started.stream { break }
        for _ in 0..<100 {
            if case .loaded = model.states[.upcoming] { break }
            try? await Task.sleep(for: .milliseconds(10))
        }
        pending.cancel()
        await pending.value

        await model.load(.english)
        if case .loaded(let page) = model.states[.upcoming] {
            #expect(page.items.first?.id.value == 1)
            #expect(page.next == 2)
        } else {
            Issue.record("Previously completed shelf was lost")
        }
        if case .loaded(let page) = model.states[.popularMovies] {
            #expect(page.items.first?.id.value == 3)
        } else {
            Issue.record("Interrupted shelf did not recover")
        }
        #expect(await upcoming.calls.count == 1)
        #expect(await popular.calls.count == 2)
    }
}
