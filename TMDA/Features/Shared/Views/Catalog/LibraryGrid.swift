import SwiftUI

struct LibraryGrid: View {
    @Environment(\.appLanguage) private var language
    let model: LocalizedListModel<CatalogItem>
    let emptyState: StateMessage

    var body: some View {
        let seed = model.seed(for: language)
        let active = model.language == language
        let pages = model.pages
        ScrollView {
            if active || seed != nil {
                VStack {
                    if active && pages.items.isEmpty && pages.next == nil && pages.error == nil {
                        emptyState
                    }
                    PosterGrid(items: active ? pages.items : seed?.items.uniqued(by: \.id) ?? [])
                }
                if active { PaginationStatus(model: pages) }
            } else {
                ProgressView { Text(verbatim: language.text("Loading")) }
            }
        }
        .paginated(by: pages, enabled: active)
        .scrollIndicators(.hidden)
        .id(language)
        .contentMargins(.all, Theater.gutter, for: .scrollContent)
        .refreshable { await model.load(language, refresh: true) }
        .task(id: language) { await model.load(language) }
    }
}
