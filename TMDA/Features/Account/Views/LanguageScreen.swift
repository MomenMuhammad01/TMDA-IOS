import SwiftUI

struct LanguageScreen: View {
    @Environment(\.dismiss) private var dismiss
    @Binding var selection: AppLanguage

    var body: some View {
        PreferenceSheet {
            ForEach(AppLanguage.allCases) { option in
                Button {
                    selection = option
                    dismiss()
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
