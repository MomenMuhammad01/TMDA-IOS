import SwiftUI

struct WatchlistScreen: View {
    @Environment(AppServices.self) private var services
    @Environment(\.appLanguage) private var language
    @Environment(AppPresentation.self) private var presentation
    let kind: MediaKind

    var body: some View {
        let session = services.session
        Group {
            if session.account == nil {
                VStack {
                    StateMessage(
                        titleKey: "Your Watchlist",
                        bodyKey: "Sign in to see the movies and TV shows you’ve saved.",
                        symbol: "bookmark"
                    )
                    Button(language.text("Sign In")) { presentation.modal = .signIn }
                        .buttonStyle(NeonButtonStyle(primary: true))
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                WatchlistLibrary(session: session, kind: kind)
                    .id(language)
                    .id(session.watchlist.scope)
            }
        }
        .navigationTitle(language.text(kind == .movie ? "Movies Watchlist" : "TV Watchlist"))
        .navigationBarTitleDisplayMode(.inline)
        .theaterScreen()
    }
}

private struct WatchlistLibrary: View {
    @Environment(\.appLanguage) private var language
    let session: SessionModel
    let kind: MediaKind

    var body: some View {
        let watchlist = session.watchlist
        let list = watchlist.list(kind)
        let active = watchlist.listLanguage == language

        ScrollView {
            if active {
                if list.items.isEmpty && list.next == nil && list.error == nil {
                    StateMessage(
                        titleKey: "Watchlist Is Empty",
                        bodyKey: "Save a title to find it here later.",
                        symbol: "bookmark"
                    )
                }
                PosterGrid(items: list.items, removeActions: true)
                PaginationStatus(model: list, fetch: fetch)
            }
        }
        .paginated(by: list, enabled: active, fetch: fetch)
        .scrollIndicators(.hidden)
        .contentMargins(.all, Theater.gutter, for: .scrollContent)
        .refreshable { await watchlist.loadList(kind, language: language, session: session, refresh: true) }
        .onChange(of: language, initial: true) { _, language in
            watchlist.prepareLists(language: language)
        }
        .task(id: list.generation) {
            await watchlist.loadList(kind, language: language, session: session)
        }
    }

    private func fetch(_ page: Int) async throws -> Page<CatalogItem> {
        try await session.watchlist.page(kind, number: page, language: language, session: session, refresh: false)
    }
}
