import SwiftUI

struct MoviesScreen: View {
    @Environment(\.appLanguage) private var language
    @State var model: BrowseModel<MovieShelf>
    @State private var featuredID: MediaID?
    let isActive: Bool
    private let shelves = MovieShelf.allCases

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
                        await model.retry(shelf, language: language)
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
            await model.load(language)
        }
        .refreshable {
            await model.load(language, refresh: true)
        }
    }
}
