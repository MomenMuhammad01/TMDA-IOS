import SwiftUI

struct LanguageScreen: View {
    let selection: AppLanguage
    let onSelect: (AppLanguage) -> Void

    var body: some View {
        PreferenceSheet(titleKey: "Language", optionCount: AppLanguage.allCases.count) {
            ForEach(AppLanguage.allCases) { option in
                Button {
                    onSelect(option)
                } label: {
                    PreferenceOptionRow(title: option.nativeName, isSelected: option == selection)
                        .environment(\.locale, option.locale)
                }
                .accessibilityAddTraits(option == selection ? .isSelected : [])
                .accessibilityIdentifier("language-" + option.rawValue)
            }
        }
    }
}
