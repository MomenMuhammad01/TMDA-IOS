import Foundation
import Testing
@testable import TMDA

struct ArtworkStoreTests {
    @Test func aDisappearingLastConsumerCancelsTheTransport() async {
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [WaitingArtworkProtocol.self]
        let session = URLSession(configuration: config)
        defer { session.invalidateAndCancel() }
        let store = ArtworkStore(session: session)
        let url = URL(string: "https://artwork.test/poster.png")!

        let request = Task { await store.image(at: url, maxPixels: 200) }
        for await _ in WaitingArtworkProtocol.started.stream { break }
        request.cancel()
        #expect(await request.value == nil)
        for await _ in WaitingArtworkProtocol.stopped.stream { break }
    }

    private final class WaitingArtworkProtocol: URLProtocol, @unchecked Sendable {
        static let started = AsyncStream<Void>.makeStream()
        static let stopped = AsyncStream<Void>.makeStream()

        override class func canInit(with request: URLRequest) -> Bool { true }
        override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
        override func startLoading() { Self.started.continuation.yield() }
        override func stopLoading() { Self.stopped.continuation.yield() }
    }
}
