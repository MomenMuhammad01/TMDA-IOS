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
                WatchlistLibrary(model: services.watchlist, kind: kind)
                    .id(language)
                    .id(services.watchlist.sessionID)
            }
        }
        .navigationTitle(language.text(kind == .movie ? "Movies Watchlist" : "TV Watchlist"))
        .navigationBarTitleDisplayMode(.inline)
        .theaterScreen()
    }
}

private struct WatchlistLibrary: View {
    @Environment(\.appLanguage) private var language
    let model: WatchlistModel
    let kind: MediaKind

    var body: some View {
        let list = model.list(kind)
        let active = model.isListActive(language: language)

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
                PaginationStatus(model: list)
            }
        }
        .paginated(by: list, enabled: active)
        .scrollIndicators(.hidden)
        .contentMargins(.all, Theater.gutter, for: .scrollContent)
        .refreshable { await model.loadList(kind, language: language, refresh: true) }
        .task { await model.loadList(kind, language: language) }
    }
}
