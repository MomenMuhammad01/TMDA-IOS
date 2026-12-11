import SwiftUI

struct PosterRail: View {
    @ScaledMetric(relativeTo: .subheadline) private var cardWidth: CGFloat = 151
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let items: [CatalogItem]

    var body: some View {
        let reduceMotion = reduceMotion
        let standardWidth = min(cardWidth, 235)
        let titleWidth = min(cardWidth * 1.08, 235)

        ScrollView(.horizontal) {
            LazyHStack(alignment: .top, spacing: 13) {
                ForEach(items.uniqued(by: \.id)) { item in
                    PosterCard(
                        item: item,
                        posterAspectRatio: PosterCard.standardAspectRatio * titleWidth / standardWidth
                    )
                        .frame(width: titleWidth, alignment: .topLeading)
                        .scrollTransition(.interactive, axis: .horizontal) { view, phase in
                            view.scaleEffect(phase.isIdentity || reduceMotion ? 1 : 0.97)
                        }
                }
            }
            .scrollTargetLayout()
        }
        .contentMargins(.horizontal, Theater.gutter, for: .scrollContent)
        .contentMargins(.vertical, 8, for: .scrollContent)
        .scrollIndicators(.hidden)
        .scrollTargetBehavior(.viewAligned(limitBehavior: .alwaysByFew))
    }
}
