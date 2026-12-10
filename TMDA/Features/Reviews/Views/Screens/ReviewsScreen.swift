import SwiftUI

struct ReviewsScreen: View {
    @Environment(AppServices.self) private var services
    @Environment(\.appLanguage) private var language
    @State private var model = PagedModel<Review>()
    @State private var displayedLanguage: AppLanguage?
    let id: MediaID
    let initial: LocalizedPage<Review>

    var body: some View {
        let seed = initial.language == language ? initial.page : nil
        let active = displayedLanguage == language
        ScrollView {
            if active || seed != nil {
                LazyVStack(spacing: 12) {
                    ForEach(active ? model.items : seed?.items.uniqued(by: \.id) ?? []) { review in ReviewCard(review: review) }
                    if active && model.items.isEmpty && model.next == nil && model.error == nil {
                        StateMessage(titleKey: "No Reviews", bodyKey: "There are no reviews in this language yet.", symbol: "text.bubble")
                    }
                }
                if active { PaginationStatus(model: model, fetch: fetch) }
            } else {
                ProgressView { Text(verbatim: language.text("Loading")) }
            }
        }
        .paginated(by: model, enabled: active, fetch: fetch)
        .scrollIndicators(.hidden)
        .id(language)
        .contentMargins(.all, Theater.gutter, for: .scrollContent)
        .navigationTitle(language.text("Reviews"))
        .theaterScreen()
        .refreshable {
            await model.start { page in
                try await services.reviews.reviews(id, page: page, language: language, refresh: true)
            }
        }
        .task(id: language) {
            if displayedLanguage == language {
                await model.resume(fetch: fetch)
            } else {
                displayedLanguage = language
                await model.start(initial: seed, fetch: fetch)
            }
        }
    }

    private func fetch(_ page: Int) async throws -> Page<Review> {
        try await services.reviews.reviews(id, page: page, language: language, refresh: false)
    }
}
