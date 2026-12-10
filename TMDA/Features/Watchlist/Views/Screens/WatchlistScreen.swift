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
                LibraryGrid(
                    revision: session.watchlist.revision,
                    showRemoveActions: true,
                    emptyState: StateMessage(
                        titleKey: "Watchlist Is Empty",
                        bodyKey: "Save a title to find it here later.",
                        symbol: "bookmark"
                    )
                ) { page, _ in
                    try await session.watchlist.page(kind, number: page, language: language, session: session)
                }
            }
        }
        .navigationTitle(language.text(kind == .movie ? "Movies Watchlist" : "TV Watchlist"))
        .navigationBarTitleDisplayMode(.inline)
        .theaterScreen()
    }
}
