import Foundation

struct CatalogItem: Identifiable, Hashable, Sendable {
    let id: MediaID
    let title: String?
    let originalTitle: String?
    let poster: String?
    let backdrop: String?
    let overview: String?
    let date: String?
    let score: Double?
    let credit: String?

    var year: Int? { date.flatMap { Int($0.prefix(4)) }.flatMap { $0 > 0 ? $0 : nil } }
}

extension CatalogItem {
    func displayTitle(_ language: AppLanguage) -> String {
        title ?? originalTitle ?? language.text("Untitled")
    }
}

enum RelatedKind: String, Sendable {
    case recommendations
    case similar

    var titleKey: String { self == .recommendations ? "Recommended" : "Similar Titles" }
}
