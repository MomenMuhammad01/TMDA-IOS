import SwiftUI

struct PreferenceSheet<Options: View>: View {
    @Environment(\.appLanguage) private var language
    @Environment(\.dismiss) private var dismiss
    @ViewBuilder var options: Options

    var body: some View {
        ScrollView {
            VStack(spacing: 10) {
                options
            }
            .buttonStyle(.plain)
            .frame(maxWidth: 480)
            .frame(maxWidth: .infinity)
        }
        .scrollIndicators(.hidden)
        .contentMargins(.horizontal, Theater.gutter, for: .scrollContent)
        .contentMargins(.top, 18, for: .scrollContent)
        .contentMargins(.bottom, 18, for: .scrollContent)
        .theaterScreen()
        .environment(\.layoutDirection, language.direction)
        .environment(\.locale, language.locale)
        .accessibilityIdentifier("preference-sheet")
        .accessibilityAction(.escape) { dismiss() }
        .presentationBackground(Theater.background)
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }
}
