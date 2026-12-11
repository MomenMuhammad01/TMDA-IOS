import Foundation
import Testing
@testable import TMDA

struct FeatureModelTests {
    @MainActor @Test func relatedLibraryReusesTheMatchingSeedAndRefreshesInTheCurrentLanguage() async throws {
        let transport = RecordingTransport([
            .init(json: #"{"page":2,"total_pages":2,"results":[{"id":8}]}"#),
            .init(json: #"{"page":1,"total_pages":1,"results":[{"id":9}]}"#),
            .init(json: #"{"page":1,"total_pages":1,"results":[{"id":10}]}"#)
        ])
        let item = try JSONDecoder().decode(TitlePayload.self, from: Data(#"{"id":7}"#.utf8)).item(.movie)
        let seed = LocalizedPage(page: Page(items: [item], number: 1, total: 2), language: .english)
        let model = LocalizedListModel(
            source: CatalogSource<MovieShelf>.related(6, .similar),
            initial: seed,
            repository: TMDBMovieRepository(client: transport.makeClient())
        )

        await model.load(.english)
        #expect(model.pages.items.map(\.id.value) == [7])
        #expect(await transport.calls.isEmpty)
        await model.pages.loadNext()
        #expect(model.pages.items.map(\.id.value) == [7, 8])
        await model.load(.arabic)
        #expect(model.pages.items.map(\.id.value) == [9])
        await model.load(.arabic, refresh: true)
        #expect(model.pages.items.map(\.id.value) == [10])

        let calls = await transport.calls
        #expect(calls.compactMap { $0.url?.path } == Array(repeating: "/3/movie/6/similar", count: 3))
        #expect(calls.first?.url?.query()?.contains("page=2") == true)
        #expect(calls.last?.url?.query()?.contains("language=ar-SA") == true)
        #expect(calls.last?.cachePolicy == .reloadIgnoringLocalCacheData)
    }

    @MainActor @Test func searchPaginatesWithinTheSelectedScopeAndClearsOnEmptyInput() async {
        let transport = RecordingTransport([
            .init(json: #"{"page":1,"total_pages":2,"results":[{"id":7}]}"#),
            .init(json: #"{"page":2,"total_pages":2,"results":[{"id":8}]}"#)
        ])
        let model = SearchModel(repository: TMDBSearchRepository(client: transport.makeClient()))
        await model.search(.init(query: "night", kind: .tv, language: .arabic))
        #expect(model.results.items.map(\.id.value) == [7])
        await model.results.loadNext()
        #expect(model.results.items.map(\.id.value) == [7, 8])

        await model.search(.init(query: "", kind: .tv, language: .arabic))
        #expect(model.results.items.isEmpty)
        let calls = await transport.calls
        #expect(calls.compactMap { $0.url?.path } == ["/3/search/tv", "/3/search/tv"])
        #expect(calls.last?.url?.query()?.contains("query=night") == true)
        #expect(calls.last?.url?.query()?.contains("page=2") == true)
    }
}
