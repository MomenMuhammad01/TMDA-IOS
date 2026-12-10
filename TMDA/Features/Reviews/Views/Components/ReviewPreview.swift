import SwiftUI

struct ReviewPreview: View {
    @Environment(\.appLanguage) private var language
    let id: MediaID
    let reviews: [Review]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeading(title: language.text("Reviews")) {
                NavigationLink(language.text("See All"), value: CatalogRoute.reviews(id))
                    .font(.subheadline.weight(.semibold))
                    .frame(minHeight: 44)
            }
            ForEach(reviews.uniqued(by: \.id).prefix(2)) { review in
                ReviewCard(review: review, preview: true)
            }
        }
        .padding(.horizontal, Theater.gutter)
    }
}
