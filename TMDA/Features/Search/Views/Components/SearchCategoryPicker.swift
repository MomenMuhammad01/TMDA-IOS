import SwiftUI

struct SearchCategoryPicker: View {
    @Environment(\.appLanguage) private var language
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Binding var selection: MediaKind

    var body: some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(spacing: 3))
            : AnyLayout(HStackLayout(spacing: 3))
        let track = RoundedRectangle(cornerRadius: typeSize.isAccessibilitySize ? 22 : 28)

        layout {
            ForEach(MediaKind.allCases, id: \.self) { kind in
                let selected = kind == selection
                Button {
                    selection = kind
                } label: {
                    Text(verbatim: language.text(kind.nameKey))
                        .font(.subheadline.weight(selected ? .bold : .medium))
                        .foregroundStyle(selected ? .primary : .secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 8)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .background {
                            if selected {
                                Capsule()
                                    .fill(Theater.accent.opacity(0.20))
                                    .overlay { Capsule().strokeBorder(Theater.accent.opacity(0.44)) }
                            }
                        }
                        .contentShape(Rectangle())
                }
                .accessibilityAddTraits(selected ? .isSelected : [])
                .accessibilityIdentifier("search-category-" + kind.rawValue)
            }
        }
        .buttonStyle(.plain)
        .padding(4)
        .background { track.fill(Theater.panel) }
        .overlay { track.strokeBorder(Theater.prism) }
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.18), value: selection)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(language.text("Result Type"))
        .accessibilityIdentifier("search-category")
    }
}
