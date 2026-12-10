import Foundation

struct TitleDetailsPayload: Decodable, Sendable {
    let title: TitlePayload
    let tagline: String?
    let genres: [Genre]?
    let runtime: Int?
    let episodeRunTime: [Int]?
    let status: String?
    let credits: Credits?
    let reviews: TMDBPage<Review>?
    let videos: Results<Video>?
    let seasons: [SeasonSummary]?
    let recommendations: TMDBPage<TitlePayload>?
    let similar: TMDBPage<TitlePayload>?

    private enum CodingKeys: String, CodingKey {
        case tagline, genres, runtime, episodeRunTime, status, credits, reviews, videos, seasons, recommendations, similar
    }

    init(from decoder: Decoder) throws {
        title = try TitlePayload(from: decoder)
        let values = try decoder.container(keyedBy: CodingKeys.self)
        tagline = try values.decodeIfPresent(String.self, forKey: .tagline)
        genres = try values.decodeIfPresent([Genre].self, forKey: .genres)
        runtime = try values.decodeIfPresent(Int.self, forKey: .runtime)
        episodeRunTime = try values.decodeIfPresent([Int].self, forKey: .episodeRunTime)
        status = try values.decodeIfPresent(String.self, forKey: .status)
        credits = try values.decodeIfPresent(Credits.self, forKey: .credits)
        reviews = try values.decodeIfPresent(TMDBPage<Review>.self, forKey: .reviews)
        videos = try values.decodeIfPresent(Results<Video>.self, forKey: .videos)
        seasons = try values.decodeIfPresent([SeasonSummary].self, forKey: .seasons)
        recommendations = try values.decodeIfPresent(TMDBPage<TitlePayload>.self, forKey: .recommendations)
        similar = try values.decodeIfPresent(TMDBPage<TitlePayload>.self, forKey: .similar)
    }

    struct Genre: Decodable { let name: String }
    struct Credits: Decodable { let cast: [CastMember] }
}
