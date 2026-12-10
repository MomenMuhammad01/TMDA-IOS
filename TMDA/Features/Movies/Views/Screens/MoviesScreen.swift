import SwiftUI

struct MoviesScreen: View {
    @Environment(AppServices.self) private var services
    @Environment(\.appLanguage) private var language
    @State private var model = BrowseModel()
    @State private var featuredID: MediaID?
    private let shelves: [Shelf] = [.nowPlaying, .upcoming, .popularMovies, .topMovies]

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 28) {
                ForEach(shelves) { shelf in
                    CatalogShelfSection(
                        shelf: shelf,
                        state: model.language == language ? model.states[shelf] ?? .loading : .loading,
                        featured: shelf == shelves.first,
                        featuredID: $featuredID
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
        .theaterScreen()
        .task(id: language) {
            if model.language != language || model.states.isEmpty {
                await model.load(shelves, language: language, catalog: services.catalog)
            }
        }
        .refreshable {
            await model.load(shelves, language: language, catalog: services.catalog, refresh: true)
        }
    }
}
