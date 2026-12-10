import Foundation
import Testing
@testable import TMDA

struct AppClientTests {
    @Test func canCallAnotherServiceWithoutTMDBAuthentication() async throws {
        struct Reply: Decodable {
            let itemCount: Int
        }

        let transport = RecordingTransport([.init(json: #"{"itemCount":2}"#)])
        let client = AppClient(
            baseURL: try #require(URL(string: "https://example.com/v1")),
            publicTransport: transport,
            privateTransport: RecordingTransport([])
        )
        let reply: Reply = try await client.send(AppRequest("items"))
        let request = try #require(await transport.calls.first)
        #expect(reply.itemCount == 2)
        #expect(request.url?.absoluteString == "https://example.com/v1/items")
        #expect(request.value(forHTTPHeaderField: "Authorization") == nil)
    }
}
