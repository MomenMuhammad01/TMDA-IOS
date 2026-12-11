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

struct TitleSectionsPayload: Decodable, Sendable {
    let title: TitlePayload
    let tagline: String?
    let genres: [Genre]?
    let credits: Credits?
    let reviews: TMDBPage<Review>?
    let videos: Results<Video>?
    let recommendations: TMDBPage<TitlePayload>?
    let similar: TMDBPage<TitlePayload>?

    private enum CodingKeys: String, CodingKey {
        case tagline, genres, credits, reviews, videos, recommendations, similar
    }

    init(from decoder: Decoder) throws {
        title = try TitlePayload(from: decoder)
        let values = try decoder.container(keyedBy: CodingKeys.self)
        tagline = try values.decodeIfPresent(String.self, forKey: .tagline)
        genres = try values.decodeIfPresent([Genre].self, forKey: .genres)
        credits = try values.decodeIfPresent(Credits.self, forKey: .credits)
        reviews = try values.decodeIfPresent(TMDBPage<Review>.self, forKey: .reviews)
        videos = try values.decodeIfPresent(Results<Video>.self, forKey: .videos)
        recommendations = try values.decodeIfPresent(TMDBPage<TitlePayload>.self, forKey: .recommendations)
        similar = try values.decodeIfPresent(TMDBPage<TitlePayload>.self, forKey: .similar)
    }

    struct Genre: Decodable { let name: String }
    struct Credits: Decodable { let cast: [CastMember] }
}
