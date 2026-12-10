import SwiftUI

struct Artwork: View {
    @Environment(AppServices.self) private var services
    @Environment(\.displayScale) private var scale
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var loaded: Loaded?

    let path: String?
    let kind: ArtworkKind
    var fallbackPath: String?
    var fallbackKind: ArtworkKind = .poster

    private struct Request: Hashable {
        let primary: URL?
        let fallback: URL?
        let pixels: Int
    }

    private struct Loaded {
        let request: Request
        let image: UIImage
    }

    var body: some View {
        GeometryReader { geometry in
            let width = min(1_536, Int(max(1, geometry.size.width) * scale))
            let pixels = ArtworkStore.renderBucket(Int(max(1, max(geometry.size.width, geometry.size.height)) * scale))
            let request = Request(
                primary: services.images.url(for: path, kind: kind, pixels: width),
                fallback: services.images.url(for: fallbackPath, kind: fallbackKind, pixels: width),
                pixels: pixels
            )
            ZStack {
                LinearGradient(
                    colors: [Theater.nightPanel, Theater.nightPanel, Theater.hotPink.opacity(0.34)],
                    startPoint: .topLeading, endPoint: .bottomTrailing
                )
                if let loaded, loaded.request == request {
                    Image(uiImage: loaded.image)
                        .resizable()
                        .scaledToFill()
                        .frame(width: geometry.size.width, height: geometry.size.height)
                } else {
                    Image(systemName: placeholderSymbol)
                        .font(.title2)
                        .foregroundStyle(Theater.brightCyan.opacity(0.57))
                }
            }
            .frame(width: geometry.size.width, height: geometry.size.height)
            .clipped()
            .task(id: request) {
                guard loaded?.request != request else { return }
                var image: UIImage?
                if let primary = request.primary {
                    image = await services.artwork.image(at: primary, maxPixels: request.pixels)
                }
                if image == nil, !Task.isCancelled, let fallback = request.fallback, fallback != request.primary {
                    image = await services.artwork.image(at: fallback, maxPixels: request.pixels)
                }
                guard !Task.isCancelled, let image else { return }
                withAnimation(reduceMotion ? nil : .easeOut(duration: 0.22)) {
                    loaded = Loaded(request: request, image: image)
                }
            }
        }
        .accessibilityHidden(true)
    }

    private var placeholderSymbol: String {
        switch kind {
        case .poster: "film"
        case .backdrop: "photo"
        case .profile: "person.crop.circle"
        case .still: "play.rectangle"
        }
    }
}
