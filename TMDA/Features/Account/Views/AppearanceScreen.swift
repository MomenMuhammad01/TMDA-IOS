import SwiftUI

struct AppearanceScreen: View {
    @Environment(\.appLanguage) private var language
    let selection: AppAppearance
    let onSelect: (AppAppearance) -> Void

    var body: some View {
        PreferenceSheet(titleKey: "Appearance", optionCount: AppAppearance.allCases.count) {
            ForEach(AppAppearance.allCases) { option in
                Button {
                    onSelect(option)
                } label: {
                    PreferenceOptionRow(title: language.text(option.nameKey), isSelected: option == selection)
                }
                .accessibilityAddTraits(option == selection ? .isSelected : [])
                .accessibilityIdentifier("appearance-" + option.rawValue)
            }
        }
    }
}
