protocol ImageConfigurationRepository: Sendable {
    func configuration() async throws -> ImageConfiguration
}

struct TMDBImageConfigurationRepository: ImageConfigurationRepository {
    let client: HTTPClient

    func configuration() async throws -> ImageConfiguration {
        struct Response: Decodable, Sendable { let images: ImageConfiguration }
        let response: Response = try await client.send(APIConfiguration.request("configuration"))
        return response.images
    }
}
