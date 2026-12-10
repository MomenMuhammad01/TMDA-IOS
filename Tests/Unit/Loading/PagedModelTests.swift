import Testing
@testable import TMDA

struct PagedModelTests {
    @MainActor @Test func pageRetainsItemsAfterFailureAndDeduplicatesOnRetry() async {
        struct Row: Identifiable, Sendable { let id: Int }
        let model = PagedModel<Row>()
        await model.start { _ in Page(items: [Row(id: 1)], number: 1, total: 2) }
        await model.loadNext { _ in throw AppError.offline }
        #expect(model.items.map(\.id) == [1])
        #expect(model.next == 2)
        #expect(model.error != nil)
        await model.loadNext { page in Page(items: [Row(id: 1), Row(id: 2)], number: page, total: 2) }
        #expect(model.items.map(\.id) == [1, 2])
        #expect(model.next == nil)
        #expect(model.error == nil)
        #expect(Page(items: [Row(id: 1)], number: 500, total: 1_001).next == nil)
    }

    @MainActor @Test func resetDiscardsAnOlderPageThatFinishesLate() async {
        struct Row: Identifiable, Sendable { let id: Int }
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
}

extension PagedModelTests {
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
        await model.loadAutomatically(page: 2, generation: model.generation, fetch: fetch)
        await model.loadAutomatically(page: 2, generation: model.generation, fetch: fetch)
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
        await model.start(initial: Page(items: [Row(id: 1)], number: 1, total: 3)) { _ in
            throw AppError.invalidResponse
        }
        let started = AsyncStream<Void>.makeStream()
        let response = AsyncStream<Void>.makeStream()
        let generation = model.generation
        let first = Task {
            await model.loadAutomatically(page: 2, generation: generation) { _ in
                started.continuation.yield()
                for await _ in response.stream { break }
                throw AppError.offline
            }
        }
        for await _ in started.stream { break }
        var unexpected = 0
        let duplicate: PagedModel<Row>.Fetch = { number in
            unexpected += 1
            return Page(items: [], number: number, total: 3)
        }
        await model.loadAutomatically(page: 2, generation: generation, fetch: duplicate)
        response.continuation.yield()
        await first.value
        await model.loadAutomatically(page: 2, generation: generation, fetch: duplicate)
        #expect(unexpected == 0)
        #expect(model.items.map(\.id) == [1])
        #expect(model.error != nil)
        await model.loadNext { Page(items: [Row(id: 2)], number: $0, total: 3) }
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
        let duplicate: PagedModel<Row>.Fetch = { Page(items: [Row(id: 1)], number: $0, total: 6) }
        await model.start(initial: Page(items: [Row(id: 1)], number: 1, total: 6), fetch: duplicate)
        await model.loadAutomatically(page: 2, generation: model.generation, fetch: duplicate)
        #expect(model.items.map(\.id) == [1])
        #expect(model.next == 4)
        #expect(model.error != nil)
    }

    private struct Row: Identifiable, Sendable { let id: Int }
}
