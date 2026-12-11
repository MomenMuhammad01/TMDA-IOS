import SwiftUI

struct AccountMenuRow: View {
    @Environment(\.appLanguage) private var language
    let key: String
    let symbol: String
    var value: String?

    var body: some View {
        HStack(spacing: 13) {
            Image(systemName: symbol)
                .foregroundStyle(Theater.accent)
                .frame(width: 34, height: 34)
                .background(.black.opacity(0.12), in: .rect(cornerRadius: 10))
                .overlay { RoundedRectangle(cornerRadius: 10).strokeBorder(Theater.prism) }
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) {
                Text(verbatim: language.text(key)).font(.headline)
                if let value { Text(verbatim: value).font(.subheadline).foregroundStyle(.secondary) }
            }
            Spacer(minLength: 8)
            Image(systemName: "chevron.forward").foregroundStyle(.secondary)
                .accessibilityHidden(true)
        }
        .padding(13)
        .frame(minHeight: 52)
        .theaterPanel(corner: 15)
        .contentShape(Rectangle())
    }
}
