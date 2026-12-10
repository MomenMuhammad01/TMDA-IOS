import SwiftUI

struct CatalogSearchField: View {
    @Environment(\.appLanguage) private var language
    @Binding var query: String
    @FocusState private var searchFocused: Bool

    var body: some View {
        HStack(spacing: 11) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(Theater.accent)
                .accessibilityHidden(true)
            TextField(language.text("Movies, shows, people"), text: $query)
                .focused($searchFocused)
                .submitLabel(.search)
                .accessibilityIdentifier("catalog-search")
                .onSubmit { searchFocused = false }
            if !query.isEmpty {
                Button {
                    query = ""
                    searchFocused = true
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .frame(width: 44, height: 44)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(language.text("Clear Search"))
            }
        }
        .padding(.horizontal, 14)
        .frame(minHeight: 54)
        .theaterPanel(corner: 18)
    }
}
