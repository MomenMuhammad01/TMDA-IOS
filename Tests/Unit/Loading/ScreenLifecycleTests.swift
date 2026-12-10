import Testing
@testable import TMDA

struct ScreenLifecycleTests {
    @MainActor @Test func detailsResumeAfterCancellationAndKeepSuccessfulState() async {
        let model = DetailModel<Int>()
        let started = AsyncStream<Void>.makeStream()
        let request = Task {
            await model.load(.english) {
                started.continuation.yield()
                try await Task.sleep(for: .seconds(60))
                return 0
            }
        }
        for await _ in started.stream { break }
        request.cancel()
        await request.value
        await model.load(.english) { 1 }
        await model.load(.english) {
            Issue.record("Same-language return unexpectedly loaded details again")
            return 0
        }
        if case .loaded(let value) = model.state {
            #expect(value == 1)
        } else {
            Issue.record("Details did not recover")
        }
        await model.load(.arabic) { 2 }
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
        let transport = RecordingTransport([
            .init(json: #"{"page":1,"total_pages":2,"results":[{"id":1}]}"#),
            .init(json: #"{"page":1,"total_pages":2,"results":[{"id":2}]}"#) {
                started.continuation.yield()
                try await Task.sleep(for: .seconds(60))
            },
            .init(json: #"{"page":1,"total_pages":2,"results":[{"id":3}]}"#)
        ])
        let repository = TMDBMovieRepository(client: transport.makeClient())
        let load: BrowseModel<MovieShelf>.Fetch = { shelf, language, refresh in
            try await repository.shelf(shelf, page: 1, language: language, refresh: refresh)
        }
        let model = BrowseModel<MovieShelf>()
        await model.load([.upcoming], language: .english, fetch: load)
        let pending = Task { await model.load([.popularMovies], language: .english, fetch: load) }
        for await _ in started.stream { break }
        pending.cancel()
        await pending.value

        await model.load([.upcoming, .popularMovies], language: .english, fetch: load)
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
        #expect(await transport.calls.count == 3)
    }
}
