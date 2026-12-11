import SwiftUI

struct PreferenceSheet<Options: View>: View {
    @Environment(\.appLanguage) private var language
    @Environment(\.dismiss) private var dismiss
    @ScaledMetric(relativeTo: .headline) private var rowHeight = 54.0
    let titleKey: String
    let optionCount: Int
    @ViewBuilder var options: Options
    private let spacing: CGFloat = 10
    private let verticalPadding: CGFloat = 18
    private let headerHeight: CGFloat = 44

    var body: some View {
        VStack(spacing: spacing) {
            HStack(spacing: 12) {
                Text(verbatim: language.text(titleKey))
                    .font(.headline)
                    .accessibilityAddTraits(.isHeader)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Button(role: .close) { dismiss() } label: {
                    Text(verbatim: language.text("Close"))
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theater.accent)
                        .frame(minWidth: 44, minHeight: headerHeight)
                        .contentShape(Rectangle())
                }
                .accessibilityIdentifier("close-preference-sheet")
            }
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: 480)
            .padding(.horizontal, Theater.gutter)

            ScrollView {
                VStack(spacing: spacing) { options }
                    .frame(maxWidth: 480)
                    .frame(maxWidth: .infinity)
            }
            .scrollIndicators(.hidden)
            .contentMargins(.horizontal, Theater.gutter, for: .scrollContent)
            .contentMargins(.bottom, verticalPadding, for: .scrollContent)
            .accessibilityIdentifier("preference-sheet")
            .accessibilityAction(.escape) { dismiss() }
        }
        .padding(.top, verticalPadding)
        .buttonStyle(.plain)
        .theaterScreen()
        .environment(\.layoutDirection, language.direction)
        .environment(\.locale, language.locale)
        .presentationBackground(Theater.background)
        .presentationDetents([.height(compactHeight), .large])
        .presentationDragIndicator(.visible)
    }

    private var compactHeight: CGFloat {
        headerHeight + 2 * verticalPadding + CGFloat(optionCount) * (rowHeight + spacing)
    }
}

struct PreferenceOptionRow: View {
    let title: String
    let isSelected: Bool

    var body: some View {
        HStack(spacing: 12) {
            Text(verbatim: title)
                .font(.headline)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
            Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                .font(.title3)
                .foregroundStyle(isSelected ? Theater.accent : Color.secondary)
                .accessibilityHidden(true)
        }
        .foregroundStyle(.primary)
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .frame(minHeight: 54)
        .theaterPanel(corner: 15)
        .contentShape(Rectangle())
    }
}
