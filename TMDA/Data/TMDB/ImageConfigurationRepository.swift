protocol ImageConfigurationRepository: Sendable {
    func configuration() async throws -> ImageConfiguration
}

struct TMDBImageConfigurationRepository: ImageConfigurationRepository {
    let client: AppClient

    func configuration() async throws -> ImageConfiguration {
        struct Response: Decodable, Sendable { let images: ImageConfiguration }
        let response: Response = try await client.send(TMDBAPI.request("configuration"))
        return response.images
    }
}
