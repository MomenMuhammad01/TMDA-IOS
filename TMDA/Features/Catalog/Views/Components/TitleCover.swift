import SwiftUI

struct TitleCover<CoverShape: Shape>: View {
    @Environment(\.appLanguage) private var language
    @Environment(\.colorScheme) private var colorScheme
    let id: MediaID
    let details: TitleDetails
    let height: CGFloat
    let insets: EdgeInsets

    let shape: CoverShape
    let edgeDepth: CGFloat
    let playLift: CGFloat

    var body: some View {
        VStack(spacing: 8) {
            CinematicArtwork(item: details.item)
                .frame(height: height)
                .background(Theater.ink)
                .overlay { Theater.artworkScrim.opacity(0.35) }
                .overlay(alignment: .top) {
                    LinearGradient(
                        colors: [colorScheme == .dark ? .black.opacity(0.58) : .white.opacity(0.78), .clear],
                        startPoint: .top, endPoint: .bottom
                    )
                    .frame(height: insets.top + 52)
                }
                .clipShape(shape)
                .overlay {
                    shape
                        .stroke(Theater.prism, lineWidth: 1)
                        .mask(alignment: .bottom) {
                            Rectangle().frame(height: edgeDepth + 1)
                        }
                }
                .shadow(color: Theater.hotPink.opacity(0.23), radius: 18, y: 5)
                .overlay(alignment: .bottom) {
                    FloatingTrailerControl(url: details.trailer)
                        .offset(y: 15 - playLift)
                }

            HStack(alignment: .center) {
                rating
                Spacer(minLength: 12)
                WatchlistButton(id: id)
            }
            .padding(.leading, insets.leading + Theater.gutter)
            .padding(.trailing, insets.trailing + Theater.gutter)
            .frame(maxWidth: Theater.maxWidth)
        }
    }

    private var rating: some View {
        Group {
            if let score = details.item.score, score.isFinite {
                ScoreView(value: score, prominent: true)
            } else {
                Label {
                    Text(verbatim: language.text("Not Rated"))
                } icon: {
                    Image(systemName: "star")
                        .foregroundStyle(.yellow)
                }
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)
            }
        }
        .foregroundStyle(.primary)
        .frame(minHeight: 56)
        .accessibilityIdentifier("title-rating")
    }
}
