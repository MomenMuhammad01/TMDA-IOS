import Foundation
import Testing
@testable import TMDA

struct CatalogRepositoryTests {
    @Test func stopsTMDBPaginationAtPage500WithoutChangingTheReportedTotal() async throws {
        let transport = RecordingTransport([
            .init(json: #"{"page":499,"total_pages":1001,"results":[]}"#),
            .init(json: #"{"page":500,"total_pages":1001,"results":[]}"#)
        ])
        let repository = TMDBMovieRepository(client: transport.makeClient())

        let beforeLimit = try await repository.shelf(.nowPlaying, page: 499, language: .english, refresh: false)
        let atLimit = try await repository.shelf(.nowPlaying, page: 500, language: .english, refresh: false)

        #expect(beforeLimit.next == 500)
        #expect(atLimit.next == nil)
        #expect(atLimit.total == 1_001)
    }

    @Test func keepsValidAverageWhenVoteCountIsMissing() throws {
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        let missingCount = try decoder.decode(TitlePayload.self, from: Data(#"{"id":1,"vote_average":8.2}"#.utf8))
        let zeroCount = try decoder.decode(TitlePayload.self, from: Data(#"{"id":2,"vote_average":0,"vote_count":0}"#.utf8))
        #expect(missingCount.item(.movie).score == 8.2)
        #expect(zeroCount.item(.tv).score == nil)
    }

    @Test func requestEncodingAndLanguage() async throws {
        let transport = RecordingTransport([
            .init(json: #"{"page":2,"total_pages":3,"results":[{"id":7,"name":null,"original_name":"An Original","poster_path":null}]}"#)
        ])
        let repository = TMDBSearchRepository(client: transport.makeClient())

        let result = try await repository.search("ليل + يوم", kind: .tv, page: 2, language: .arabic)
        let calls = await transport.calls
        let request = try #require(calls.first)
        let url = try #require(request.url)
        let query = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems
        #expect(url.scheme == "https")
        #expect(url.path == "/3/search/tv")
        #expect(url.absoluteString.contains("%2B"))
        #expect(query?.contains(URLQueryItem(name: "query", value: "ليل + يوم")) == true)
        #expect(query?.contains(URLQueryItem(name: "language", value: "ar-SA")) == true)
        #expect(query?.contains(where: { $0.name == "region" }) == false)
        #expect(request.value(forHTTPHeaderField: "Authorization") == "Bearer test-token")
        #expect(result.items.first?.displayTitle(.arabic) == "An Original")
        #expect(result.next == 3)
    }

    @Test func shelfRefreshBypassesTheHTTPCache() async throws {
        let page = RecordingTransport.Response(json: #"{"page":1,"total_pages":1,"results":[]}"#)
        let transport = RecordingTransport([page, page])
        let repository = TMDBMovieRepository(client: transport.makeClient())

        _ = try await repository.shelf(.nowPlaying, page: 1, language: .arabic, refresh: false)
        _ = try await repository.shelf(.nowPlaying, page: 1, language: .arabic, refresh: true)

        let calls = await transport.calls
        #expect(calls.count == 2)
        #expect(calls.first?.url == calls.last?.url)
        #expect(calls.map(\.cachePolicy) == [.useProtocolCachePolicy, .reloadIgnoringLocalCacheData])
    }

    @Test func titleKeepsArabicNameAndFillsMissingOverviewAndTrailer() async throws {
        let transport = RecordingTransport([
            .init(json: #"{"id":8,"title":"فيلم","overview":"","videos":{"results":[]}}"#),
            .init(json: #"{"id":8,"title":"Film","overview":"English overview","videos":{"results":[{"site":"YouTube","key":"abc_123","type":"Trailer","official":true}]}}"#)
        ])
        let details = try await TMDBMovieRepository(client: transport.makeClient()).details(8, language: .arabic)
        let calls = await transport.calls
        #expect(details.item.title == "فيلم")
        #expect(details.item.overview == "English overview")
        #expect(details.trailer?.host == "www.youtube.com")
        #expect(calls[1].url?.query()?.contains("language=en-US") == true)
    }

    @Test func tvOwnsSeasonMetadataAndLocalizedEpisodeRuntime() async throws {
        let transport = RecordingTransport([
            .init(json: #"{"id":9,"name":"Series","episode_run_time":[47],"seasons":[{"id":11,"season_number":2}]}"#)
        ])
        let repository = TMDBTVRepository(client: transport.makeClient())

        let details = try await repository.details(9, language: .english)

        #expect(details.item.id == MediaID(kind: .tv, value: 9))
        #expect(details.runtime == 47)
        #expect(details.seasons.map(\.seasonNumber) == [2])
        #expect(await transport.calls.first?.url?.path == "/3/tv/9")
    }
}
