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
