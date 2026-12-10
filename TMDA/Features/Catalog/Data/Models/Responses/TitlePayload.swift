import Foundation

struct TitlePayload: Decodable, Sendable {
    let id: Int
    let title: String?
    let name: String?
    let originalTitle: String?
    let originalName: String?
    let posterPath: String?
    let backdropPath: String?
    let profilePath: String?
    let overview: String?
    let releaseDate: String?
    let firstAirDate: String?
    let voteAverage: Double?
    let voteCount: Int?
    let knownForDepartment: String?
    let character: String?
    let job: String?
    let mediaType: String?

    func item(_ kind: MediaKind, fallbackOverview: String? = nil) -> CatalogItem {
        CatalogItem(
            id: MediaID(kind: kind, value: id), title: title?.nonBlank ?? name?.nonBlank,
            originalTitle: originalTitle?.nonBlank ?? originalName?.nonBlank,
            poster: kind == .person ? profilePath : posterPath, backdrop: backdropPath,
            overview: overview?.nonBlank ?? fallbackOverview?.nonBlank,
            date: releaseDate?.nonBlank ?? firstAirDate?.nonBlank,
            score: score,
            credit: character?.nonBlank ?? job?.nonBlank ?? knownForDepartment?.nonBlank
        )
    }

    private var score: Double? {
        guard let voteAverage, (0...10).contains(voteAverage),
              voteCount.map({ $0 > 0 }) ?? (voteAverage > 0) else { return nil }
        return voteAverage
    }
}
