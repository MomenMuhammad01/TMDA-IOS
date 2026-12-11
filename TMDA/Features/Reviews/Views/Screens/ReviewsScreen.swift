import SwiftUI

struct ReviewsScreen: View {
    @Environment(\.appLanguage) private var language
    @State var model: LocalizedListModel<Review>

    var body: some View {
        let seed = model.seed(for: language)
        let active = model.language == language
        let pages = model.pages
        ScrollView {
            if active || seed != nil {
                LazyVStack(spacing: 12) {
                    ForEach(active ? pages.items : seed?.items.uniqued(by: \.id) ?? []) { review in ReviewCard(review: review) }
                    if active && pages.items.isEmpty && pages.next == nil && pages.error == nil {
                        StateMessage(titleKey: "No Reviews", bodyKey: "There are no reviews in this language yet.", symbol: "text.bubble")
                    }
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
        .navigationTitle(language.text("Reviews"))
        .theaterScreen()
        .refreshable { await model.load(language, refresh: true) }
        .task(id: language) { await model.load(language) }
    }
}
