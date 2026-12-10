import SwiftUI

struct MoviesScreen: View {
    @Environment(AppServices.self) private var services
    @Environment(\.appLanguage) private var language
    @State private var model = BrowseModel<MovieShelf>()
    @State private var featuredID: MediaID?
    let isActive: Bool
    private let shelves = MovieShelf.allCases

    private var fetchShelf: BrowseModel<MovieShelf>.Fetch {
        let repository = services.movies
        return { shelf, language, refresh in
            try await repository.shelf(shelf, page: 1, language: language, refresh: refresh)
        }
    }

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 28) {
                ForEach(shelves) { shelf in
                    CatalogShelfSection(
                        titleKey: shelf.titleKey,
                        shelfID: shelf.rawValue,
                        destination: { .movies(.shelf(shelf), $0) },
                        state: model.language == language ? model.states[shelf] ?? .loading : .loading,
                        featured: shelf == shelves.first,
                        featuredID: $featuredID,
                        isActive: isActive
                    ) {
                        await model.retry(shelf, language: language, fetch: fetchShelf)
                    }
                }
            }
            .frame(maxWidth: Theater.maxWidth)
            .frame(maxWidth: .infinity)
            .padding(.top, 10)
            .padding(.bottom, 24)
        }
        .scrollIndicators(.hidden)
        .theaterScreen()
        .task(id: language) {
            await model.load(shelves, language: language, fetch: fetchShelf)
        }
        .refreshable {
            await model.load(shelves, language: language, fetch: fetchShelf, refresh: true)
        }
    }
}
