import SwiftUI

struct LibraryGrid: View {
    @Environment(\.appLanguage) private var language
    @State private var model = PagedModel<CatalogItem>()
    @State private var activeScope: Scope?
    var initial: LocalizedPage<CatalogItem>?
    @State private var appliedMutation = 0
    var accountScope: UUID?
    var watchlistChanges: [MediaID: WatchlistModel.Change] = [:]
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
                .paginated(by: model, enabled: active, fetch: fetchPage)
            } else {
                ProgressView { Text(verbatim: language.text("Loading")) }
            }
        }
        .scrollIndicators(.hidden)
        .id(scope)
        .contentMargins(.all, Theater.gutter, for: .scrollContent)
        .refreshable { await model.reloadLoaded { page in try await fetch(page, true) } }
        .task(id: watchlistChanges.values.map(\.revision).max()) {
            let changes = watchlistChanges.filter { $0.value.revision > appliedMutation }
            guard activeScope == scope, let newest = changes.values.map(\.revision).max() else { return }
            model.remove(Set(changes.filter { !$0.value.saved }.keys))
            if model.next != nil || changes.values.contains(where: \.saved) {
                await model.reloadLoaded { page in try await fetch(page, true) }
            }
            if !Task.isCancelled { appliedMutation = newest }
        }
        .task(id: scope) {
            if activeScope == scope {
                await model.resume(fetch: fetchPage)
            } else {
                activeScope = scope
                await model.start(initial: seed, fetch: fetchPage)
            }
        }
    }

    private func fetchPage(_ page: Int) async throws -> Page<CatalogItem> {
        try await fetch(page, false)
    }
}
