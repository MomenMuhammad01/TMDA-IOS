import SwiftUI

struct ExpandableBiography: View {
    @Environment(\.appLanguage) private var language
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var expanded = false
    @State private var fullHeight: CGFloat = 0
    @State private var previewHeight: CGFloat = 0
    let text: String

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            biography
                .lineLimit(expanded ? nil : 4)
                .accessibilityIdentifier("person-biography")
                .background(alignment: .topLeading) {
                    biography
                        .hidden()
                        .onGeometryChange(for: CGFloat.self, of: { $0.size.height }) { fullHeight = $0 }
                }
                .background(alignment: .topLeading) {
                    biography
                        .lineLimit(4)
                        .hidden()
                        .onGeometryChange(for: CGFloat.self, of: { $0.size.height }) { previewHeight = $0 }
                }

            if fullHeight > previewHeight + 1, previewHeight > 0 {
                Button {
                    withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.24)) {
                        expanded.toggle()
                    }
                } label: {
                    Label(language.text(expanded ? "Read Less" : "Read More"), systemImage: expanded ? "chevron.up" : "chevron.down")
                        .font(.subheadline.weight(.semibold))
                        .frame(minHeight: 44)
                }
                .buttonStyle(.plain)
                .foregroundStyle(Theater.accent)
                .accessibilityIdentifier("biography-toggle")
            }
        }
    }

    private var biography: some View {
        Text(verbatim: text)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}
