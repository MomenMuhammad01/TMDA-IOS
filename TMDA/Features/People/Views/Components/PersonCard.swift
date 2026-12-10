import SwiftUI

struct PersonCard: View {
    @Environment(\.appLanguage) private var language
    @Environment(\.dynamicTypeSize) private var typeSize
    let id: Int
    let name: String?
    let photo: String?
    let credit: String?

    var body: some View {
        NavigationLink(value: CatalogRoute.item(MediaID(kind: .person, value: id))) {
            VStack(alignment: .leading, spacing: 0) {
                Artwork(path: photo, kind: .profile)
                    .aspectRatio(0.85, contentMode: .fit)

                VStack(alignment: .leading, spacing: 3) {
                    Text(verbatim: name?.nonBlank ?? language.text("Unknown Person"))
                        .font(.subheadline.weight(.bold))
                        .lineLimit(typeSize.isAccessibilitySize ? nil : 1)
                        .truncationMode(.tail)
                    if let credit = credit?.nonBlank {
                        Text(verbatim: credit)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(typeSize.isAccessibilitySize ? nil : 1)
                            .truncationMode(.tail)
                    } else if !typeSize.isAccessibilitySize {
                        Text(verbatim: "–")
                            .font(.caption)
                            .hidden()
                            .accessibilityHidden(true)
                    }
                }
                .padding(10)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .background(Theater.panel)
            .clipShape(.rect(cornerRadius: 14))
            .overlay { RoundedRectangle(cornerRadius: 14).strokeBorder(Theater.prism, lineWidth: 1) }
            .contentShape(.rect(cornerRadius: 14))
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("person-card-\(id)")
    }
}
