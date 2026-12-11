import Foundation
import Observation

@MainActor
@Observable
final class AppServices {
    private let movies: any MovieRepository
    private let television: any TVRepository
    private let people: any PeopleRepository
    private let search: any SearchRepository
    private let reviews: any ReviewRepository

    let session: SessionModel
    let watchlist: WatchlistModel
    let artwork: ArtworkModel

    private init(client: HTTPClient) {
        let accounts = TMDBAccountRepository(client: client)
        movies = TMDBMovieRepository(client: client)
        television = TMDBTVRepository(client: client)
        people = TMDBPeopleRepository(client: client)
        search = TMDBSearchRepository(client: client)
        reviews = TMDBReviewRepository(client: client)
        let session = SessionModel(
            authentication: TMDBAuthRepository(
                client: client, accounts: accounts, vault: KeychainSessionVault()
            ),
            accounts: accounts
        )
        self.session = session
        watchlist = WatchlistModel(repository: TMDBWatchlistRepository(client: client), session: session)
        artwork = ArtworkModel(configuration: TMDBImageConfigurationRepository(client: client))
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
        let client = APIConfiguration.makeClient(
            token: token,
            publicTransport: URLSession(configuration: publicConfig, delegate: NoRedirects(), delegateQueue: nil),
            privateTransport: URLSession(configuration: privateConfig, delegate: NoRedirects(), delegateQueue: nil)
        )

        return AppServices(client: client)
    }

    func movieBrowseModel() -> BrowseModel<MovieShelf> {
        BrowseModel(repository: movies)
    }

    func televisionBrowseModel() -> BrowseModel<TVShelf> {
        BrowseModel(repository: television)
    }

    func movieLibraryModel(
        source: CatalogSource<MovieShelf>, initial: LocalizedPage<CatalogItem>
    ) -> LocalizedListModel<CatalogItem> {
        LocalizedListModel(source: source, initial: initial, repository: movies)
    }

    func televisionLibraryModel(
        source: CatalogSource<TVShelf>, initial: LocalizedPage<CatalogItem>
    ) -> LocalizedListModel<CatalogItem> {
        LocalizedListModel(source: source, initial: initial, repository: television)
    }

    func movieDetailsModel(id: Int) -> DetailModel<MovieDetails> {
        DetailModel(id: id, repository: movies)
    }

    func televisionDetailsModel(id: Int) -> DetailModel<TVDetails> {
        DetailModel(id: id, repository: television)
    }

    func personModel(id: Int) -> DetailModel<PersonDetails> {
        DetailModel(id: id, repository: people)
    }

    func seasonModel(series: Int, number: Int) -> DetailModel<Season> {
        DetailModel(series: series, number: number, repository: television)
    }

    func episodeModel(series: Int, season: Int, number: Int) -> DetailModel<Episode> {
        DetailModel(series: series, season: season, number: number, repository: television)
    }

    func reviewsModel(id: MediaID, initial: LocalizedPage<Review>) -> LocalizedListModel<Review> {
        LocalizedListModel(id: id, initial: initial, repository: reviews)
    }

    func searchModel() -> SearchModel {
        SearchModel(repository: search)
    }
}
