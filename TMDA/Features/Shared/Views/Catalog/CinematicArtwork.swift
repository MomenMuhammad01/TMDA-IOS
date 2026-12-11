import SwiftUI

struct CinematicArtwork: View {
    let item: CatalogItem

    var body: some View {
        GeometryReader { geometry in
            if geometry.size.width < 520, let poster = item.poster {
                Artwork(path: poster, kind: .poster, fallbackPath: item.backdrop, fallbackKind: .backdrop)
            } else {
                Artwork(path: item.backdrop, kind: .backdrop, fallbackPath: item.poster)
            }
        }
        .accessibilityHidden(true)
    }
}
