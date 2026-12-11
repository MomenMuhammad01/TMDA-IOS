import SwiftUI
import YouTubePlayerKit

struct TrailerPlayer: View {
    @Environment(\.appLanguage) private var language
    @Environment(\.scenePhase) private var scenePhase
    @State private var player: YouTubePlayer?
    @State private var failed = false
    let url: URL
    let onClose: () -> Void

    var body: some View {
        GeometryReader { viewport in
            let width = min(720, max(200, viewport.size.width - Theater.gutter * 2))
            let height = max(200, min(width * 3 / 4, viewport.size.height - 60))

            VStack(alignment: .trailing, spacing: 8) {
                Button(action: close) {
                    Image(systemName: "xmark")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Theater.brightCyan)
                        .frame(width: 32, height: 32)
                        .background {
                            Circle()
                                .fill(Theater.nightPanel)
                                .overlay { Circle().strokeBorder(Theater.prism, lineWidth: 1.3) }
                                .shadow(color: Theater.brightCyan.opacity(0.24), radius: 6, x: -2)
                                .shadow(color: Theater.hotPink.opacity(0.20), radius: 6, x: 2)
                        }
                        .frame(width: 44, height: 44, alignment: .trailing)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(language.text("Close Trailer"))
                .accessibilityIdentifier("trailer-close")

                if failed {
                    VStack(spacing: 12) {
                        StateMessage(
                            titleKey: "Trailer Unavailable",
                            bodyKey: "This trailer couldn’t play here. It may be available on YouTube.",
                            symbol: "exclamationmark.circle"
                        )
                        Link(destination: url) {
                            Label(language.text("Open in YouTube"), systemImage: "arrow.up.right.square")
                        }
                        .buttonStyle(NeonButtonStyle())
                        .accessibilityIdentifier("trailer-youtube-fallback")
                    }
                    .padding(.bottom, 12)
                } else if let player {
                    // YouTube manages loading and buffering once its view is mounted.
                    YouTubePlayerView(player)
                        .frame(width: width, height: height)
                        .onReceive(player.statePublisher) { state in
                            if case .error = state { fail() }
                        }
                } else {
                    ProgressView(language.text("Loading Trailer"))
                        .frame(width: width, height: height)
                }
            }
            .frame(width: width)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .background { Color.black.opacity(0.75).ignoresSafeArea() }
        .environment(\.colorScheme, .dark)
        .accessibilityElement(children: .contain)
        .accessibilityAction(.escape, close)
        .onDisappear(perform: releasePlayer)
        .task(id: scenePhase) {
            if let player {
                if scenePhase == .background { await player.setMediaPlaybackSuspended(true) }
                if scenePhase == .active { await player.setMediaPlaybackSuspended(false) }
                return
            }
            guard scenePhase == .active, !failed else { return }
            guard let source = YouTubePlayer.Source(url: url) else {
                fail()
                return
            }
            player = YouTubePlayer(
                source: source,
                parameters: .init(autoPlay: true, language: language.rawValue),
                configuration: .init(fullscreenMode: .web, openURLAction: .init { _, _ in })
            )
        }
    }

    private func fail() {
        failed = true
        releasePlayer()
    }

    private func close() {
        releasePlayer()
        onClose()
    }

    private func releasePlayer() {
        guard let activePlayer = player else { return }
        player = nil
        Task {
            await activePlayer.pauseMediaPlayback()
            await activePlayer.closeMediaPresentation()
        }
    }
}
