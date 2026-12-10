import SwiftUI

struct BrowserLink<Label: View>: View {
    let destination: URL
    @ViewBuilder var label: Label
    @State private var pendingURL: URL?

    var body: some View {
        Link(destination: destination) { label }
            .environment(\.openURL, OpenURLAction { url in
                pendingURL = url
                return .handled
            })
            .background {
                SafariPresenter(pendingURL: $pendingURL)
                    .frame(width: 0, height: 0)
                    .accessibilityHidden(true)
            }
    }
}
