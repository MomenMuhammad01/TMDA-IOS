import SwiftUI

struct TitleCover<CoverShape: Shape>: View {
    @Environment(\.appLanguage) private var language
    @Environment(\.colorScheme) private var colorScheme
    let item: CatalogItem
    let trailer: URL?
    let height: CGFloat
    let insets: EdgeInsets

    let shape: CoverShape
    let edgeDepth: CGFloat
    let playLift: CGFloat

    var body: some View {
        VStack(spacing: 8) {
            CinematicArtwork(item: item)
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
                    FloatingTrailerControl(url: trailer)
                        .offset(y: 15 - playLift)
                }

            HStack(alignment: .center) {
                rating
                Spacer(minLength: 12)
                WatchlistButton(id: item.id)
            }
            .padding(.leading, insets.leading + Theater.gutter)
            .padding(.trailing, insets.trailing + Theater.gutter)
            .frame(maxWidth: Theater.maxWidth)
        }
    }

    private var rating: some View {
        Group {
            if let score = item.score, score.isFinite {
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

private struct FloatingTrailerControl: View {
    static let diameter: CGFloat = 56

    @Environment(\.appLanguage) private var language
    @Environment(AppPresentation.self) private var presentation
    @State private var showsUnavailable = false
    let url: URL?

    var body: some View {
        Group {
            if let url {
                Button { presentation.trailer = url } label: { playIcon }
                    .accessibilityLabel(language.text("Watch Trailer"))
            } else {
                Button {
                    showsUnavailable = true
                } label: {
                    playIcon.opacity(0.72)
                }
                .accessibilityLabel(language.text("Trailer Unavailable"))
                .alert(language.text("Trailer Unavailable"), isPresented: $showsUnavailable) {
                    Button(language.text("OK"), role: .cancel) {}
                } message: {
                    Text(verbatim: language.text("No playable trailer is available for this title."))
                }
            }
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("title-trailer")
    }

    private var playIcon: some View {
        Image(systemName: "play.fill")
            .font(.system(size: 20, weight: .semibold))
            .offset(x: 1)
            .foregroundStyle(.white)
            .shadow(color: .black.opacity(0.68), radius: 2, y: 1)
            .frame(width: Self.diameter, height: Self.diameter)
            .overlay { Circle().strokeBorder(Theater.prism, lineWidth: 1.8) }
            .shadow(color: Theater.brightCyan.opacity(0.28), radius: 10, x: -3)
            .shadow(color: Theater.hotPink.opacity(0.30), radius: 11, x: 3)
            .contentShape(Circle())
    }
}
