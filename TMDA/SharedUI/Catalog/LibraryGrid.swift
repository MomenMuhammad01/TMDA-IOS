import SwiftUI

struct LibraryGrid: View {
    @Environment(\.appLanguage) private var language
    @State private var activeLanguage: AppLanguage?
    @State private var model = PagedModel<CatalogItem>()
    var initial: LocalizedPage<CatalogItem>?
    let emptyState: StateMessage
    let fetch: (Int, Bool) async throws -> Page<CatalogItem>

    var body: some View {
        let seed = initial?.language == language ? initial?.page : nil
        let active = activeLanguage == language
        ScrollView {
            if active || seed != nil {
                VStack {
                    if active && model.items.isEmpty && model.next == nil && model.error == nil {
                        emptyState
                    }
                    PosterGrid(items: active ? model.items : seed?.items.uniqued(by: \.id) ?? [])
                }
                if active { PaginationStatus(model: model, fetch: fetchPage) }
            } else {
                ProgressView { Text(verbatim: language.text("Loading")) }
            }
        }
        .paginated(by: model, enabled: active, fetch: fetchPage)
        .scrollIndicators(.hidden)
        .id(language)
        .contentMargins(.all, Theater.gutter, for: .scrollContent)
        .refreshable { await model.start { page in try await fetch(page, true) } }
        .task(id: language) {
            if activeLanguage == language {
                await model.resume(fetch: fetchPage)
            } else {
                activeLanguage = language
                await model.start(initial: seed, fetch: fetchPage)
            }
        }
    }

    private func fetchPage(_ page: Int) async throws -> Page<CatalogItem> {
        try await fetch(page, false)
    }
}
