import SwiftUI

struct TitleHeader: View {
    @Environment(\.appLanguage) private var language
    let details: TitleDetails

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(verbatim: details.item.displayTitle(language))
                .font(.system(.largeTitle, design: .rounded, weight: .heavy))
                .accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier("title-heading")
            if let tagline = details.tagline {
                Text(verbatim: tagline)
                    .foregroundStyle(.secondary)
                    .italic()
            }
            let metadata = [
                details.item.year.map(language.number),
                details.runtime.map(minutes),
                details.genres.first
            ].compactMap { $0 }
            if !metadata.isEmpty {
                Text(verbatim: metadata.formatted(.list(type: .and).locale(language.locale)))
                    .foregroundStyle(.secondary)
            }
        }
    }

    private func minutes(_ count: Int) -> String {
        Duration.seconds(count * 60).formatted(.units(allowed: [.hours, .minutes], width: .abbreviated).locale(language.locale))
    }
}

struct TitleOverview: View {
    @Environment(\.appLanguage) private var language
    let overview: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionHeading(title: language.text("Overview"))
            Text(verbatim: overview ?? language.text("No overview available."))
                .foregroundStyle(overview == nil ? .secondary : .primary)
        }
    }
}

struct RelatedTitlesSection: View {
    @Environment(\.appLanguage) private var language
    let id: MediaID
    let kind: RelatedKind
    let page: Page<CatalogItem>

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeading(title: language.text(kind.titleKey)) {
                NavigationLink(language.text("See All"), value: CatalogRoute.related(id, kind, LocalizedPage(page: page, language: language)))
                    .font(.subheadline.weight(.semibold))
                    .frame(minHeight: 44)
            }
            .padding(.horizontal, Theater.gutter)
            PosterRail(items: Array(page.items.prefix(12)))
        }
    }
}
