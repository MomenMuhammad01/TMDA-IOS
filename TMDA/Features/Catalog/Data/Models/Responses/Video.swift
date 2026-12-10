import Foundation

struct Results<Value: Decodable & Sendable>: Decodable, Sendable {
    let results: [Value]
}

struct Video: Decodable, Sendable {
    let key: String?
    let site: String?
    let type: String?
    let official: Bool?

    var url: URL? {
        guard site == "YouTube", let key, !key.isEmpty, key.utf8.allSatisfy({
            (48...57).contains($0) || (65...90).contains($0) || (97...122).contains($0) || $0 == 45 || $0 == 95
        }) else { return nil }
        return URL(string: "https://www.youtube.com/watch?v=" + key)
    }
}

extension Array where Element == Video {
    var trailerURL: URL? {
        for (kind, officialOnly) in [("Trailer", true), ("Trailer", false), ("Teaser", false)] {
            if let url = lazy.filter({ $0.type == kind && (!officialOnly || $0.official == true) })
                .compactMap(\.url).first {
                return url
            }
        }
        return nil
    }
}
