import SwiftUI

struct FeatureCard: View {
    @Environment(\.appLanguage) private var language
    @ScaledMetric(relativeTo: .title2) private var height = 278.0
    let item: CatalogItem

    var body: some View {
        ZStack(alignment: .bottomLeading) {
            Theater.ink
            CinematicArtwork(item: item)
            Theater.artworkScrim

            VStack(alignment: .leading, spacing: 7) {
                Text(verbatim: item.displayTitle(language))
                    .font(.system(.title2, design: .rounded, weight: .heavy))
                    .lineLimit(3)
                HStack(spacing: 12) {
                    if let year = item.year {
                        Text(verbatim: language.number(year))
                            .font(.subheadline)
                            .monospacedDigit()
                    }
                    if let score = item.score { ScoreView(value: score) }
                }
            }
            .padding(.horizontal, 19)
            .padding(.bottom, 17)
        }
        .frame(height: min(height, 410))
        .foregroundStyle(.white)
        .clipShape(.rect(cornerRadius: 22))
        .overlay { RoundedRectangle(cornerRadius: 22).strokeBorder(Theater.prism, lineWidth: 1) }
        .shadow(color: Theater.brightCyan.opacity(0.15), radius: 10, x: -3, y: -2)
        .shadow(color: Theater.hotPink.opacity(0.16), radius: 10, x: 4, y: 5)
        .accessibilityElement(children: .combine)
    }
}
