import SwiftUI

struct CatalogShelfSection: View {
    @Environment(\.appLanguage) private var language
    @Environment(\.dynamicTypeSize) private var typeSize
    let shelf: Shelf
    let state: LoadState<Page<CatalogItem>>
    let featured: Bool
    @Binding var featuredID: MediaID?
    let isActive: Bool
    @State private var attempt = 0
    @State private var lastAttempt = 0
    let retry: () async -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if !featured {
                SectionHeading(title: language.text(shelf.titleKey)) {
                    if case .loaded(let page) = state, !page.items.isEmpty {
                        NavigationLink(value: CatalogRoute.shelf(shelf, LocalizedPage(page: page, language: language))) {
                            HStack(spacing: 5) {
                                Text(verbatim: language.text("See All"))
                                Image(systemName: "chevron.forward")
                                    .imageScale(.small)
                                    .accessibilityHidden(true)
                            }
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Theater.accent)
                            .frame(minHeight: 44)
                        }
                        .accessibilityHint(language.text(shelf.titleKey))
                        .accessibilityIdentifier("shelf-" + shelf.rawValue)
                    }
                }
                .padding(.horizontal, Theater.gutter)
            }

            switch state {
            case .loading:
                ProgressView { Text(verbatim: language.text("Loading")) }
                    .frame(maxWidth: .infinity, minHeight: featured ? 240 : 128)
            case .loaded(let page) where page.items.isEmpty:
                Text(verbatim: language.text("No titles available right now."))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, Theater.gutter)
            case .loaded(let page):
                let items = page.items
                if featured && !typeSize.isAccessibilitySize {
                    FeaturedRail(featuredID: $featuredID, items: Array(items.uniqued(by: \.id).prefix(5)), isActive: isActive)
                } else {
                    PosterRail(items: Array(items.prefix(12)))
                }
            case .failed(let key):
                StateMessage(titleKey: "Couldn’t Load", bodyKey: key, symbol: "film.slash") {
                    attempt += 1
                }
            }
        }
        .task(id: attempt) {
            guard attempt != lastAttempt, case .failed = state else { return }
            lastAttempt = attempt
            await retry()
        }
    }
}
