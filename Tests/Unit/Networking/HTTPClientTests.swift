import Foundation
import Testing
@testable import TMDA

struct HTTPClientTests {
    @Test func canCallAnotherServiceWithoutTMDBAuthentication() async throws {
        struct Reply: Decodable {
            let itemCount: Int
        }

        let transport = RecordingTransport([.init(json: #"{"itemCount":2}"#)])
        let client = HTTPClient(
            baseURL: try #require(URL(string: "https://example.com/v1")),
            publicTransport: transport,
            privateTransport: RecordingTransport([])
        )
        let reply: Reply = try await client.send(HTTPRequest("items"))
        let request = try #require(await transport.calls.first)
        #expect(reply.itemCount == 2)
        #expect(request.url?.absoluteString == "https://example.com/v1/items")
        #expect(request.value(forHTTPHeaderField: "Authorization") == nil)
    }

    @Test func sendsTheSelectedHTTPMethod() async throws {
        struct Reply: Decodable {}
        let transport = RecordingTransport(Array(repeating: .init(json: "{}"), count: 4))
        let client = HTTPClient(
            baseURL: try #require(URL(string: "https://example.com")),
            publicTransport: transport,
            privateTransport: RecordingTransport([])
        )
        for method in [HTTPRequest.Method.put, .patch, .head, .options] {
            let _: Reply = try await client.send(HTTPRequest("items", method: method))
        }
        #expect(await transport.calls.map(\.httpMethod) == ["PUT", "PATCH", "HEAD", "OPTIONS"])
    }
}
