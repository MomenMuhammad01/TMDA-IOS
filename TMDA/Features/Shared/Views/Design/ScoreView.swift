import SwiftUI

struct ScoreView: View {
    @Environment(\.appLanguage) private var language
    let value: Double
    var prominent = false

    var body: some View {
        HStack(spacing: prominent ? 8 : 4) {
            star
            number.monospacedDigit()
        }
        .font((prominent ? Font.title3 : Font.subheadline).weight(.semibold))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(language.text("TMDB Rating"))
        .accessibilityValue(formattedScore)
    }

    private var formattedScore: String {
        value.formatted(.number.precision(.fractionLength(1)).locale(language.locale))
    }

    private var star: some View {
        Image(systemName: "star.fill")
            .foregroundStyle(.yellow)
            .accessibilityHidden(true)
    }

    private var number: some View {
        Text(verbatim: formattedScore)
            .fixedSize(horizontal: true, vertical: false)
    }
}
