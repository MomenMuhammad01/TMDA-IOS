import Foundation
import Observation

@MainActor
@Observable
final class AppPresentation {
    enum Modal: String, Identifiable {
        case signIn
        var id: Self { self }
    }

    var modal: Modal?
    var trailer: URL?
}
