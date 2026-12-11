import SwiftUI

struct SeeAllMoviesScreen: View {
    @Environment(\.appLanguage) private var language
    @State var model: LocalizedListModel<CatalogItem>
    let source: CatalogSource<MovieShelf>

    private var titleKey: String {
        switch source {
        case .shelf(let shelf): shelf.titleKey
        case .related(_, let kind): kind.titleKey
        }
    }

    var body: some View {
        LibraryGrid(
            model: model,
            emptyState: StateMessage(
                titleKey: "No Titles",
                bodyKey: "No titles available right now.",
                symbol: "film"
            )
        )
        .navigationTitle(language.text(titleKey))
        .navigationBarTitleDisplayMode(.inline)
        .theaterScreen()
    }
}
