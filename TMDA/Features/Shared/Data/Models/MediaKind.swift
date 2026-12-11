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
}

struct MediaID: Hashable, Sendable {
    let kind: MediaKind
    let value: Int

    var path: String { "\(kind.rawValue)/\(value)" }
}
