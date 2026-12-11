import Testing
@testable import TMDA

struct PagedModelTests {
    @MainActor @Test func pageRetainsItemsAfterFailureAndDeduplicatesOnRetry() async {
        let model = PagedModel<Row>()
        var attempts = 0
        await model.start { page in
            if page == 1 { return Page(items: [Row(id: 1)], number: 1, total: 2) }
            attempts += 1
            if attempts == 1 { throw AppError.offline }
            return Page(items: [Row(id: 1), Row(id: 2)], number: page, total: 2)
        }
        await model.loadNext()
        #expect(model.items.map(\.id) == [1])
        #expect(model.next == 2)
        #expect(model.error != nil)
        await model.loadNext()
        #expect(model.items.map(\.id) == [1, 2])
        #expect(model.next == nil)
        #expect(model.error == nil)
        #expect(Page(items: [Row(id: 1)], number: 500, total: 1_001).next == 501)
    }

    @MainActor @Test func resetDiscardsAnOlderPageThatFinishesLate() async {
        let model = PagedModel<Row>()
        let oldRequest = AsyncStream<Void>.makeStream()
        let started = AsyncStream<Void>.makeStream()
        let previous = Task {
            await model.start { number in
                started.continuation.yield()
                for await _ in oldRequest.stream { break }
                return Page(items: [Row(id: 1)], number: number, total: 1)
            }
        }
        for await _ in started.stream { break }
        await model.start { number in Page(items: [Row(id: 2)], number: number, total: 1) }
        oldRequest.continuation.yield()
        oldRequest.continuation.finish()
        started.continuation.finish()
        await previous.value
        #expect(model.items.map(\.id) == [2])
    }

    @MainActor @Test func reusesSeedAndOnlyRequestsTheNextPage() async {
        let model = PagedModel<Row>()
        var requests: [Int] = []
        let fetch: PagedModel<Row>.Fetch = { number in
            requests.append(number)
            return Page(items: [Row(id: 2)], number: number, total: 2)
        }

        await model.start(initial: Page(items: [Row(id: 1)], number: 1, total: 2), fetch: fetch)
        await model.resume(fetch: fetch)
        #expect(requests.isEmpty)
        #expect(model.items.map(\.id) == [1])
        await model.loadAutomatically(page: 2, generation: model.generation)
        await model.loadAutomatically(page: 2, generation: model.generation)
        #expect(requests == [2])
        #expect(model.items.map(\.id) == [1, 2])
        #expect(model.next == nil)
    }

    @Test func thresholdUsesScrollableDistanceAndViewport() {
        #expect(!ScrollPagination.shouldLoad(offset: 479, content: 1_000, viewport: 400, threshold: 0.8))
        #expect(ScrollPagination.shouldLoad(offset: 480, content: 1_000, viewport: 400, threshold: 0.8))
        #expect(!ScrollPagination.shouldLoad(offset: 480, content: 1_400, viewport: 400, threshold: 0.8))
        #expect(ScrollPagination.shouldLoad(offset: 0, content: 320, viewport: 400, threshold: 0.8))
        #expect(!ScrollPagination.shouldLoad(offset: 0, content: 320, viewport: 0, threshold: 0.8))
        #expect(!ScrollPagination.shouldLoad(
            offset: 3_580, content: 3_167, viewport: 717, threshold: 0.8
        ))
        #expect(ScrollPagination.shouldLoad(
            offset: 2_450, content: 3_167, viewport: 717, threshold: 0.8
        ))
    }

    @MainActor @Test func automaticRequestIsSingleFlightAndExplicitRetryClearsError() async {
        let model = PagedModel<Row>()
        let started = AsyncStream<Void>.makeStream()
        let response = AsyncStream<Void>.makeStream()
        var requests = 0
        await model.start(initial: Page(items: [Row(id: 1)], number: 1, total: 3)) { number in
            requests += 1
            if requests == 1 {
                started.continuation.yield()
                for await _ in response.stream { break }
                throw AppError.offline
            }
            return Page(items: [Row(id: 2)], number: number, total: 3)
        }
        let generation = model.generation
        let first = Task { await model.loadAutomatically(page: 2, generation: generation) }
        for await _ in started.stream { break }
        await model.loadAutomatically(page: 2, generation: generation)
        response.continuation.yield()
        await first.value
        await model.loadAutomatically(page: 2, generation: generation)
        #expect(requests == 1)
        #expect(model.items.map(\.id) == [1])
        #expect(model.error != nil)
        await model.loadNext()
        #expect(requests == 2)
        #expect(model.error == nil)
        #expect(model.next == 3)
    }

    @MainActor @Test func cancellationCanResumeAnInterruptedInitialLoad() async {
        let model = PagedModel<Row>()
        let started = AsyncStream<Void>.makeStream()
        let initial = Task {
            await model.start { number in
                started.continuation.yield()
                try await Task.sleep(for: .seconds(60))
                return Page(items: [Row(id: 0)], number: number, total: 3)
            }
        }
        for await _ in started.stream { break }
        initial.cancel()
        await initial.value
        #expect(!model.loading)
        #expect(model.error == nil)
        await model.resume { Page(items: [Row(id: 1)], number: $0, total: 2) }
        #expect(model.items.map(\.id) == [1])
        #expect(model.next == 2)
    }

    @MainActor @Test func duplicateOnlyPagesStopAndRetainTheirRetryCursor() async {
        let model = PagedModel<Row>()
        await model.start(initial: Page(items: [Row(id: 1)], number: 1, total: 6)) {
            Page(items: [Row(id: 1)], number: $0, total: 6)
        }
        await model.loadAutomatically(page: 2, generation: model.generation)
        #expect(model.items.map(\.id) == [1])
        #expect(model.next == 4)
        #expect(model.error != nil)
    }

    private struct Row: Identifiable, Sendable { let id: Int }
}
