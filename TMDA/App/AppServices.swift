import Foundation
import Observation

@MainActor
@Observable
final class AppServices {
    let catalog: any CatalogRepository
    let session: SessionModel
    let artwork = ArtworkStore()
    private(set) var images = ImageConfiguration.fallback
    @ObservationIgnored private var didLoadImages = false

    init(catalog: any CatalogRepository, session: SessionModel) {
        self.catalog = catalog
        self.session = session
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

        return AppServices(
            catalog: TMDBCatalogRepository(remote: TMDBCatalogRemoteDataSource(client: client)),
            session: SessionModel(repository: TMDBAccountRepository(
                remote: TMDBAccountRemoteDataSource(client: client), vault: KeychainSessionVault()
            ))
        )
    }

    func loadImageConfiguration() async {
        guard !didLoadImages else { return }
        didLoadImages = true
        do {
            let config = try await catalog.imageConfiguration()
            try Task.checkCancellation()
            images = config
        } catch {
            didLoadImages = false
        }
    }
}
