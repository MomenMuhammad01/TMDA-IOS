import SafariServices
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

private struct SafariPresenter: UIViewControllerRepresentable {
    @Binding var pendingURL: URL?

    func makeUIViewController(context: Context) -> UIViewController {
        UIViewController()
    }

    func updateUIViewController(_ controller: UIViewController, context: Context) {
        guard let url = pendingURL else { return }
        let request = $pendingURL
        Task { @MainActor [weak controller] in
            guard request.wrappedValue == url else { return }
            request.wrappedValue = nil
            guard var presenter = controller?.viewIfLoaded?.window?.rootViewController else { return }
            while let presented = presenter.presentedViewController {
                presenter = presented
            }
            guard !(presenter is SFSafariViewController), !presenter.isBeingDismissed else { return }
            presenter.present(SFSafariViewController(url: url), animated: true)
        }
    }
}
