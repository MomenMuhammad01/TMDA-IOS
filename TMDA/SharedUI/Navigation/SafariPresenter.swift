import SafariServices
import SwiftUI

struct SafariPresenter: UIViewControllerRepresentable {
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
