import SwiftUI

struct PosterCard: View {
    static let standardAspectRatio: CGFloat = 2 / 3.06

    @Environment(\.appLanguage) private var language
    @Environment(\.dynamicTypeSize) private var typeSize
    let item: CatalogItem
    var posterAspectRatio = PosterCard.standardAspectRatio
    var removingFromWatchlist = false

    var body: some View {
        NavigationLink(value: CatalogRoute.item(item.id)) {
            VStack(alignment: .leading, spacing: 7) {
                Artwork(path: item.poster, kind: .poster)
                    .aspectRatio(posterAspectRatio, contentMode: .fit)
                    .background(Theater.ink)
                    .overlay {
                        if !typeSize.isAccessibilitySize { Theater.artworkScrim }
                    }
                    .overlay(alignment: .bottomLeading) {
                        if !typeSize.isAccessibilitySize {
                            caption
                                .foregroundStyle(.white)
                                .padding(.horizontal, 14)
                                .padding(.bottom, 13)
                        }
                    }
                    .clipShape(PosterBezel())
                    .overlay {
                        PosterBezel().strokeBorderGradient()
                    }
                    .shadow(color: Theater.ink.opacity(0.6), radius: 7, x: 3, y: 6)
                if typeSize.isAccessibilitySize {
                    caption.foregroundStyle(.primary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .topLeading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .overlay(alignment: .topTrailing) {
            WatchlistButton(id: item.id, placement: removingFromWatchlist ? .savedCard : .card)
                .padding(.top, 7)
                .padding(.trailing, 3)
        }
    }

    private var caption: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(verbatim: item.displayTitle(language))
                .font(.subheadline.weight(.bold))
                .lineLimit(typeSize.isAccessibilitySize ? nil : 2)
            if let credit = item.credit {
                Text(verbatim: credit)
                    .font(.caption)
                    .lineLimit(typeSize.isAccessibilitySize ? nil : 2)
            } else {
                HStack(spacing: 7) {
                    if let year = item.year {
                        Text(verbatim: language.number(year))
                            .font(.caption2)
                            .monospacedDigit()
                    }
                    if let score = item.score {
                        ScoreView(value: score)
                    }
                }
            }
        }
    }
}
