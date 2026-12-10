import SwiftUI

struct MoviesScreen: View {
    @Environment(AppServices.self) private var services
    @Environment(\.appLanguage) private var language
    @State private var model = BrowseModel()
    @State private var featuredID: MediaID?
    let isActive: Bool
    private let shelves: [Shelf] = [.nowPlaying, .upcoming, .popularMovies, .topMovies]

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 28) {
                ForEach(shelves) { shelf in
                    CatalogShelfSection(
                        shelf: shelf,
                        state: model.language == language ? model.states[shelf] ?? .loading : .loading,
                        featured: shelf == shelves.first,
                        featuredID: $featuredID,
                        isActive: isActive
                    ) {
                        await model.retry(shelf, language: language, catalog: services.catalog)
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
            await model.load(shelves, language: language, catalog: services.catalog)
        }
        .refreshable {
            await model.load(shelves, language: language, catalog: services.catalog, refresh: true)
        }
    }
}
