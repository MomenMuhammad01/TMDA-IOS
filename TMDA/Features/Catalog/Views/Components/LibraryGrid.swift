import SwiftUI

struct LibraryGrid: View {
    @Environment(\.appLanguage) private var language
    @State private var model = PagedModel<CatalogItem>()
    @State private var activeScope: Scope?
    var revision: UUID?
    var showRemoveActions = false
    let emptyState: StateMessage
    let fetch: (Int, Bool) async throws -> Page<CatalogItem>

    private struct Scope: Equatable {
        let language: AppLanguage
        let revision: UUID?
    }

    private var scope: Scope {
        Scope(language: language, revision: revision)
    }

    var body: some View {
        ScrollView {
            if activeScope == scope {
                if model.items.isEmpty && model.next == nil && model.error == nil {
                    emptyState
                }
                PosterGrid(items: model.items, removeActions: showRemoveActions)
                PaginationFooter(model: model) {
                    Task { await model.loadNext(fetch: fetchPage) }
                }
            } else {
                ProgressView { Text(verbatim: language.text("Loading")) }
            }
        }
        .contentMargins(.all, Theater.gutter, for: .scrollContent)
        .refreshable { await model.start { page in try await fetch(page, true) } }
        .task(id: scope) {
            activeScope = scope
            await model.start(fetch: fetchPage)
        }
    }

    private func fetchPage(_ page: Int) async throws -> Page<CatalogItem> {
        try await fetch(page, false)
    }
}
