import SwiftUI

struct CatalogLibraryScreen: View {
    enum Source {
        case shelf(Shelf)
        case related(MediaID, RelatedKind)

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

    var body: some View {
        LibraryGrid(
            emptyState: StateMessage(
                titleKey: "No Titles",
                bodyKey: "No titles available right now.",
                symbol: "film"
            )
        ) { page, refresh in
            switch source {
            case .shelf(let shelf):
                try await services.catalog.shelf(shelf, page: page, language: language, refresh: refresh)
            case .related(let id, let kind):
                try await services.catalog.related(kind, to: id, page: page, language: language)
            }
        }
        .navigationTitle(language.text(source.titleKey))
        .navigationBarTitleDisplayMode(.inline)
        .theaterScreen()
    }
}
