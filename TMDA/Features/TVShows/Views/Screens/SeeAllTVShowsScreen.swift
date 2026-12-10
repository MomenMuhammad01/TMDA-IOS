import SwiftUI

struct SeeAllTVShowsScreen: View {
    enum Source: Hashable {
        case shelf(TVShelf)
        case related(Int, RelatedKind)

        var titleKey: String {
            switch self {
            case .shelf(let shelf): shelf.titleKey
            case .related(_, let kind): kind.titleKey
            }
        }
    }

    @Environment(AppServices.self) private var services
    @Environment(\.appLanguage) private var language
    let source: Source
    let initial: LocalizedPage<CatalogItem>

    var body: some View {
        LibraryGrid(
            initial: initial,
            emptyState: StateMessage(
                titleKey: "No Titles",
                bodyKey: "No titles available right now.",
                symbol: "film"
            )
        ) { page, refresh in
            switch source {
            case .shelf(let shelf):
                try await services.television.shelf(shelf, page: page, language: language, refresh: refresh)
            case .related(let id, let kind):
                try await services.television.related(kind, to: id, page: page, language: language, refresh: refresh)
            }
        }
        .navigationTitle(language.text(source.titleKey))
        .navigationBarTitleDisplayMode(.inline)
        .theaterScreen()
    }
}
