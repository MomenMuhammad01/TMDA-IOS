import SwiftUI

struct PaginationFooter<Item: Identifiable & Sendable>: View where Item.ID: Sendable {
    @Environment(\.appLanguage) private var language
    let model: PagedModel<Item>
    let load: () -> Void

    var body: some View {
        if model.loading {
            ProgressView { Text(verbatim: language.text("Loading")) }
                .frame(maxWidth: .infinity)
                .padding(18)
        } else if let error = model.error {
            StateMessage(titleKey: "Couldn’t Load", bodyKey: error, symbol: "arrow.clockwise.circle", retry: load)
        } else if model.next != nil {
            Button(action: load) {
                Text(verbatim: language.text("Load More"))
                    .frame(minHeight: 28)
            }
            .buttonStyle(.bordered)
            .accessibilityIdentifier("load-more")
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
        }
    }
}
