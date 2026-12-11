import SwiftUI

struct AppearanceScreen: View {
    @Environment(\.appLanguage) private var language
    @Binding var selection: AppAppearance

    var body: some View {
        PreferenceSheet {
            ForEach(AppAppearance.allCases) { option in
                Button {
                    selection = option
                } label: {
                    PreferenceOptionRow(title: language.text(option.nameKey), isSelected: option == selection)
                }
                .accessibilityAddTraits(option == selection ? .isSelected : [])
                .accessibilityIdentifier("appearance-" + option.rawValue)
            }
        }
    }
}
