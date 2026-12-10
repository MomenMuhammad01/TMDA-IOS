import Foundation

enum RelatedKind: String, Sendable {
    case recommendations
    case similar

    var titleKey: String { self == .recommendations ? "Recommended" : "Similar Titles" }
}
