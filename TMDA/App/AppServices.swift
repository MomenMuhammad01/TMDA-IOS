import Foundation
import Observation

@MainActor
@Observable
final class AppServices {
    let movies: any MovieRepository
    let television: any TVRepository
    let people: any PeopleRepository
    let search: any SearchRepository
    let reviews: any ReviewRepository
    let session: SessionModel
    let artwork = ArtworkStore()
    private(set) var images = ImageConfiguration.fallback
    @ObservationIgnored private var didLoadImages = false

    private let client: AppClient

    private init(client: AppClient) {
        let accounts = TMDBAccountRepository(client: client)
        self.client = client
        movies = TMDBMovieRepository(client: client)
        television = TMDBTVRepository(client: client)
        people = TMDBPeopleRepository(client: client)
        search = TMDBSearchRepository(client: client)
        reviews = TMDBReviewRepository(client: client)
        session = SessionModel(
            authentication: TMDBAuthRepository(
                client: client, accounts: accounts, vault: KeychainSessionVault()
            ),
            accounts: accounts,
            watchlists: TMDBWatchlistRepository(client: client)
        )
    }

    static func make() -> AppServices {
        let publicConfig = URLSessionConfiguration.default
        publicConfig.timeoutIntervalForRequest = 20
        publicConfig.httpShouldSetCookies = false
        publicConfig.urlCache = URLCache(memoryCapacity: 6 * 1024 * 1024, diskCapacity: 24 * 1024 * 1024)

        let privateConfig = URLSessionConfiguration.ephemeral
        privateConfig.urlCache = nil
        privateConfig.httpCookieStorage = nil
        privateConfig.urlCredentialStorage = nil
        privateConfig.timeoutIntervalForRequest = 20

        let token = Bundle.main.object(forInfoDictionaryKey: "TMDBReadToken") as? String ?? ""
        let client = TMDBAPI.makeClient(
            token: token,
            publicTransport: URLSession(configuration: publicConfig, delegate: NoRedirects(), delegateQueue: nil),
            privateTransport: URLSession(configuration: privateConfig, delegate: NoRedirects(), delegateQueue: nil)
        )

        return AppServices(client: client)
    }

    func loadImageConfiguration() async {
        guard !didLoadImages else { return }
        didLoadImages = true
        do {
            struct Configuration: Decodable { let images: ImageConfiguration }
            let response: Configuration = try await client.send(TMDBAPI.request("configuration"))
            try Task.checkCancellation()
            images = response.images
        } catch {
            didLoadImages = false
        }
    }
}
