import SwiftUI

struct FeaturedRail: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Binding var featuredID: MediaID?
    let items: [CatalogItem]

    var body: some View {
        let reduceMotion = reduceMotion
        return VStack(spacing: 1) {
            ScrollView(.horizontal) {
                LazyHStack(spacing: 15) {
                    ForEach(items) { item in
                        NavigationLink(value: CatalogRoute.item(item.id)) {
                            FeatureCard(item: item)
                        }
                        .buttonStyle(.plain)
                        .containerRelativeFrame(.horizontal) { available, _ in
                            min(690, available)
                        }
                        .overlay(alignment: .topTrailing) {
                            WatchlistButton(id: item.id, placement: .card)
                                .padding(.top, 10)
                                .padding(.trailing, 6)
                        }
                        .scrollTransition(.interactive, axis: .horizontal) { view, phase in
                            view
                                .scaleEffect(phase.isIdentity || reduceMotion ? 1 : 0.967)
                                .opacity(phase.isIdentity || reduceMotion ? 1 : 0.87)
                        }
                        .id(item.id)
                    }
                }
                .scrollTargetLayout()
            }
            .contentMargins(.horizontal, Theater.gutter, for: .scrollContent)
            .contentMargins(.vertical, 12, for: .scrollContent)
            .scrollTargetBehavior(.viewAligned(limitBehavior: .alwaysByOne))
            .scrollPosition(id: $featuredID)
            .scrollIndicators(.hidden)

            if items.count > 1 {
                HStack(spacing: 7) {
                    ForEach(items) { item in
                        let selected = item.id == featuredID || (featuredID == nil && item.id == items.first?.id)
                        Capsule()
                            .fill(selected ? Theater.accent : Theater.edge)
                            .frame(width: selected ? 26 : 6, height: 5)
                            .shadow(color: selected ? Theater.brightCyan.opacity(0.75) : .clear, radius: 7)
                    }
                }
                .animation(reduceMotion ? nil : .easeOut(duration: 0.24), value: featuredID)
                .accessibilityHidden(true)
            }
        }
    }
}
