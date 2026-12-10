import SwiftUI

struct ReviewsScreen: View {
    @Environment(AppServices.self) private var services
    @Environment(\.appLanguage) private var language
    @State private var model = PagedModel<Review>()
    @State private var displayedLanguage: AppLanguage?
    let id: MediaID

    var body: some View {
        ScrollView {
            if displayedLanguage == language {
                LazyVStack(spacing: 12) {
                    ForEach(model.items) { review in ReviewCard(review: review) }
                }
                if model.items.isEmpty && model.next == nil && model.error == nil {
                    StateMessage(titleKey: "No Reviews", bodyKey: "There are no reviews in this language yet.", symbol: "text.bubble")
                }
                PaginationFooter(model: model) {
                    Task { await model.loadNext(fetch: fetch) }
                }
            } else {
                ProgressView { Text(verbatim: language.text("Loading")) }
            }
        }
        .contentMargins(.all, Theater.gutter, for: .scrollContent)
        .navigationTitle(language.text("Reviews"))
        .theaterScreen()
        .task(id: language) {
            displayedLanguage = language
            await model.start(fetch: fetch)
        }
    }

    private func fetch(_ page: Int) async throws -> Page<Review> {
        try await services.catalog.reviews(id, page: page, language: language)
    }
}
