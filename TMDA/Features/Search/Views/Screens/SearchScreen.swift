import SwiftUI

struct SearchScreen: View {
    @Environment(AppServices.self) private var services
    @Environment(\.appLanguage) private var language
    @Binding var query: String
    @State private var kind = MediaKind.movie
    @State private var model = SearchModel()

    private var scope: SearchModel.Scope {
        .init(query: query.nonBlank ?? "", kind: kind, language: language)
    }
    var body: some View {
        let scope = scope
        let fetch: PagedModel<CatalogItem>.Fetch = { page in
            try await model.fetch(scope, page: page, repository: services.search)
        }
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                CatalogSearchField(query: $query)
                SearchCategoryPicker(selection: $kind)
                searchResults
                if model.activeScope == scope {
                    PaginationStatus(model: model.results, fetch: fetch)
                }
            }
            .frame(maxWidth: Theater.maxWidth)
            .frame(maxWidth: .infinity)
        }
        .paginated(by: model.results, enabled: model.activeScope == scope, fetch: fetch)
        .scrollIndicators(.hidden)
        .contentMargins(.all, Theater.gutter, for: .scrollContent)
        .scrollDismissesKeyboard(.interactively)
        .theaterScreen()
        .task(id: scope) {
            await model.search(scope, repository: services.search)
        }
    }

    @ViewBuilder
    private var searchResults: some View {
        let scope = scope
        if scope.query.isEmpty {
            StateMessage(titleKey: "Find Your Next Watch", bodyKey: "Search for movies, TV shows, and people.", symbol: "magnifyingglass")
        } else if model.activeScope == scope {
            VStack {
                if model.results.items.isEmpty && model.results.next == nil && model.results.error == nil {
                    StateMessage(titleKey: "No Results", bodyKey: "Try a different name or switch the result type.", symbol: "magnifyingglass")
                }
                PosterGrid(items: model.results.items)
            }
        } else {
            ProgressView { Text(verbatim: language.text("Searching")) }
                .frame(maxWidth: .infinity)
                .padding(28)
        }
    }
}
