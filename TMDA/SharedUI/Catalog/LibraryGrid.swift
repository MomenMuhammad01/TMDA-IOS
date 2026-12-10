import SwiftUI

struct LibraryGrid: View {
    @Environment(\.appLanguage) private var language
    @State private var model = PagedModel<CatalogItem>()
    @State private var activeScope: Scope?
    var initial: LocalizedPage<CatalogItem>?
    @State private var appliedEdits: [MediaID: Bool] = [:]
    var accountScope: UUID?
    var watchlistEdits: [MediaID: Bool] = [:]
    var showRemoveActions = false
    let emptyState: StateMessage
    let fetch: (Int, Bool) async throws -> Page<CatalogItem>

    private struct Scope: Hashable {
        let language: AppLanguage
        let account: UUID?
    }

    private var scope: Scope { Scope(language: language, account: accountScope) }

    var body: some View {
        let seed = initial?.language == language ? initial?.page : nil
        let active = activeScope == scope
        ScrollView {
            if active || seed != nil {
                VStack {
                    if active && model.items.isEmpty && model.next == nil && model.error == nil {
                        emptyState
                    }
                    PosterGrid(items: active ? model.items : seed?.items.uniqued(by: \.id) ?? [], removeActions: showRemoveActions)
                }
                if active { PaginationStatus(model: model, fetch: fetchPage) }
            } else {
                ProgressView { Text(verbatim: language.text("Loading")) }
            }
        }
        .paginated(by: model, enabled: active, fetch: fetchPage)
        .scrollIndicators(.hidden)
        .id(scope)
        .contentMargins(.all, Theater.gutter, for: .scrollContent)
        .refreshable { await model.start { page in try await fetch(page, true) } }
        .task(id: watchlistEdits) {
            guard activeScope == scope else { return }
            let changes = watchlistEdits.filter { appliedEdits[$0.key] != $0.value }
            if !changes.isEmpty {
                model.remove(Set(changes.filter { !$0.value }.keys))
                if model.next != nil || changes.values.contains(true) {
                    await model.reloadLoaded(fetch: fetchPage)
                }
            }
            if !Task.isCancelled { appliedEdits = watchlistEdits }
        }
        .task(id: scope) {
            if activeScope == scope {
                await model.resume(fetch: fetchPage)
            } else {
                activeScope = scope
                appliedEdits = watchlistEdits
                await model.start(initial: seed, fetch: fetchPage)
            }
        }
    }

    private func fetchPage(_ page: Int) async throws -> Page<CatalogItem> {
        try await fetch(page, false)
    }
}
