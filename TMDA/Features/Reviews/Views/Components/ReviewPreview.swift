import SwiftUI

struct ReviewPreview: View {
    @Environment(\.appLanguage) private var language
    let id: MediaID
    let page: Page<Review>

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeading(title: language.text("Reviews")) {
                NavigationLink(language.text("See All"), value: CatalogRoute.reviews(id, LocalizedPage(page: page, language: language)))
                    .font(.subheadline.weight(.semibold))
                    .frame(minHeight: 44)
            }
            ForEach(page.items.uniqued(by: \.id).prefix(2)) { review in
                ReviewCard(review: review, preview: true)
            }
        }
        .padding(.horizontal, Theater.gutter)
    }
}
