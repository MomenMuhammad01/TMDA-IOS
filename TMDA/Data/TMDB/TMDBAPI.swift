import Foundation

enum TMDBAPI {
    static let host = "api.themoviedb.org"

    static func makeClient(token: String, publicTransport: any AppTransport, privateTransport: any AppTransport) -> AppClient {
        let headers = token.nonBlank.map { ["Authorization": "Bearer " + $0] }
        return AppClient(
            baseURL: URL(string: "https://" + host + "/3")!,
            headers: headers,
            convertSnakeCase: true,
            publicTransport: publicTransport,
            privateTransport: privateTransport,
            validateResponse: validate
        )
    }

    static func request(
        _ path: String, method: AppRequest.Method = .get, query: [URLQueryItem] = [],
        sessionID: String? = nil, bypassCache: Bool = false
    ) -> AppRequest {
        let sessionQuery = sessionID.map { [URLQueryItem(name: "session_id", value: $0)] } ?? []
        return AppRequest(
            path, method: method, query: query + sessionQuery,
            isPrivate: sessionID != nil || path.hasPrefix("authentication/"), bypassCache: bypassCache
        )
    }

    private static func validate(_ status: Int, _ data: Data) throws {
        struct Status: Decodable {
            let success: Bool?
            let statusCode: Int?
        }

        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        let response = try? decoder.decode(Status.self, from: data)
        guard !(200..<300).contains(status) || response?.success == false else { return }

        switch status {
        case 404 where response?.statusCode == 3: throw AppError.rejected(http: 401, code: 3)
        case 404: throw AppError.notFound
        case 429: throw AppError.rateLimited
        case 500...599: throw AppError.unavailable
        default: throw AppError.rejected(http: status, code: response?.statusCode)
        }
    }
}

func languageQuery(_ language: AppLanguage, page: Int? = nil) -> [URLQueryItem] {
    let query = [URLQueryItem(name: "language", value: language.apiCode)]
    return query + (page.map { [URLQueryItem(name: "page", value: String($0))] } ?? [])
}

struct TMDBMutation: Decodable, Sendable {
    let success: Bool?
    let statusCode: Int?
}

extension AppError {
    var sessionInvalid: Bool {
        guard case let .rejected(http, code) = self else { return false }
        return http == 401 && (code == 17 || code == 35)
    }

    var messageKey: String {
        switch self {
        case .missingConfiguration: "TMDB access is missing. Configure the app’s API Read Access Token."
        case .offline: "Check your internet connection and try again."
        case .unavailable: "TMDB is temporarily unavailable. Try again in a moment."
        case .invalidResponse: "TMDB returned an unexpected response. Try again."
        case .notFound: "This item is no longer available on TMDB."
        case .rateLimited: "Too many requests. Wait a moment and try again."
        case .invalidCredentials: "The username or password was rejected. Check your details and try again."
        case .storage: "Your session could not be updated on this device. Try again."
        case .rejected(401, 17), .rejected(401, 35): "Your session ended. Sign in again to use your watchlist."
        case .rejected(401, _), .rejected(403, _): "TMDB denied this request. Check your access and try again."
        case .rejected: "TMDB couldn’t complete this request. Try again."
        }
    }
}

extension Error {
    var tmdbMessageKey: String { (self as? AppError ?? .unavailable).messageKey }
}
