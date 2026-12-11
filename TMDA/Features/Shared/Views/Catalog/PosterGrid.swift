import SwiftUI

struct PosterGrid: View {
    @Environment(\.dynamicTypeSize) private var typeSize
    let items: [CatalogItem]
    var removeActions = false

    var body: some View {
        LazyVGrid(
            columns: [GridItem(.adaptive(minimum: typeSize.isAccessibilitySize ? 205 : 115, maximum: 245), spacing: 15, alignment: .topLeading)],
            alignment: .leading, spacing: 22
        ) {
            ForEach(items) { item in
                if item.id.kind == .person {
                    PersonCard(
                        id: item.id.value, name: item.title ?? item.originalTitle, photo: item.poster, credit: item.credit
                    )
                } else {
                    PosterCard(item: item, removingFromWatchlist: removeActions)
                }
            }
        }
    }
}
