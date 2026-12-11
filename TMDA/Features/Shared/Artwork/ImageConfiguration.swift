import Foundation

enum ArtworkKind {
    case poster, backdrop, profile, still
}

struct ImageConfiguration: Decodable, Sendable {
    let secureBaseUrl: URL
    let posterSizes: [String]
    let backdropSizes: [String]
    let profileSizes: [String]
    let stillSizes: [String]

    // TMDB's documented CDN and published sizes keep images usable if configuration is unavailable.
    static let fallback = Self(
        secureBaseUrl: URL(string: "https://image.tmdb.org/t/p/")!,
        posterSizes: ["w185", "w342", "w500", "w780", "original"],
        backdropSizes: ["w300", "w780", "w1280", "original"],
        profileSizes: ["w45", "w185", "h632", "original"],
        stillSizes: ["w92", "w185", "w300", "original"]
    )

    func url(for path: String?, kind: ArtworkKind, pixels: Int) -> URL? {
        guard secureBaseUrl.scheme == "https", secureBaseUrl.host == "image.tmdb.org",
              let path, path.first == "/" else { return nil }
        let filename = String(path.dropFirst())
        guard !filename.isEmpty, filename != ".", filename != "..",
              filename.utf8.allSatisfy({ (48...57).contains($0) || (65...90).contains($0)
                  || (97...122).contains($0) || [45, 46, 95].contains($0) }) else { return nil }

        let sizes = switch kind {
        case .poster: posterSizes
        case .backdrop: backdropSizes
        case .profile: profileSizes
        case .still: stillSizes
        }
        let widths = sizes.compactMap { size -> Int? in
            guard size.first == "w" else { return nil }
            return Int(size.dropFirst())
        }.sorted()
        let size: String
        if let width = widths.first(where: { $0 >= pixels }) ?? widths.last {
            size = "w\(width)"
        } else if let first = sizes.first {
            size = first
        } else {
            return nil
        }
        return secureBaseUrl.appending(path: size).appending(path: filename)
    }
}
