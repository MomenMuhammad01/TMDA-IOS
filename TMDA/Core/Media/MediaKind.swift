import Foundation

enum MediaKind: String, CaseIterable, Sendable {
    case movie
    case tv
    case person

    var nameKey: String {
        switch self {
        case .movie: "Movies"
        case .tv: "TV Shows"
        case .person: "People"
        }
    }

    var symbol: String {
        switch self {
        case .movie: "film"
        case .tv: "tv"
        case .person: "person.crop.circle"
        }
    }
}

struct MediaID: Hashable, Sendable {
    let kind: MediaKind
    let value: Int

    var path: String { "\(kind.rawValue)/\(value)" }
}
