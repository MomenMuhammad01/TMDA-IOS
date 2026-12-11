import Foundation

actor HTTPClient {
    private let baseURL: URL
    private let headers: [String: String]?
    private let publicTransport: any HTTPTransport
    private let privateTransport: any HTTPTransport
    private let validateResponse: @Sendable (Int, Data) throws -> Void
    private let convertSnakeCase: Bool

    init(
        baseURL: URL, headers: [String: String]? = [:], convertSnakeCase: Bool = false,
        publicTransport: any HTTPTransport, privateTransport: any HTTPTransport,
        validateResponse: @escaping @Sendable (Int, Data) throws -> Void = HTTPClient.validateHTTPStatus
    ) {
        self.baseURL = baseURL
        self.headers = headers
        self.convertSnakeCase = convertSnakeCase
        self.publicTransport = publicTransport
        self.privateTransport = privateTransport
        self.validateResponse = validateResponse
    }

    func send<Response: Decodable & Sendable>(_ endpoint: HTTPRequest) async throws -> Response {
        try await send(endpoint, body: nil as String?)
    }

    func send<Response: Decodable & Sendable, Body: Encodable & Sendable>(
        _ endpoint: HTTPRequest, body: Body?
    ) async throws -> Response {
        guard let headers else { throw AppError.missingConfiguration }
        try Task.checkCancellation()
        guard var url = URLComponents(url: baseURL, resolvingAgainstBaseURL: false),
              url.scheme == "https", url.host != nil else { throw AppError.invalidResponse }

        url.path += (url.path.hasSuffix("/") ? "" : "/") + endpoint.path
        url.queryItems = endpoint.query.isEmpty ? nil : endpoint.query
        // Form-decoded query parameters need a literal plus to be percent-encoded.
        url.percentEncodedQuery = url.percentEncodedQuery?.replacingOccurrences(of: "+", with: "%2B")
        guard let requestURL = url.url else { throw AppError.invalidResponse }

        var request = URLRequest(url: requestURL)
        if endpoint.isPrivate || endpoint.bypassCache {
            request.cachePolicy = .reloadIgnoringLocalCacheData
        }
        request.httpMethod = endpoint.method.rawValue
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        for (field, value) in headers {
            request.setValue(value, forHTTPHeaderField: field)
        }
        if let body {
            let encoder = JSONEncoder()
            if convertSnakeCase { encoder.keyEncodingStrategy = .convertToSnakeCase }
            request.httpBody = try encoder.encode(body)
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        }

        let data: Data
        let response: HTTPURLResponse
        do {
            (data, response) = try await (endpoint.isPrivate ? privateTransport : publicTransport).send(request)
        } catch let error as URLError {
            if Task.isCancelled || error.code == .cancelled { throw CancellationError() }
            switch error.code {
            case .notConnectedToInternet, .networkConnectionLost, .cannotFindHost, .cannotConnectToHost:
                throw AppError.offline
            default:
                throw AppError.unavailable
            }
        }

        let decoder = JSONDecoder()
        if convertSnakeCase { decoder.keyDecodingStrategy = .convertFromSnakeCase }
        try validateResponse(response.statusCode, data)

        do {
            return try decoder.decode(Response.self, from: data)
        } catch {
            throw AppError.invalidResponse
        }
    }

    static func validateHTTPStatus(_ status: Int, _: Data) throws {
        switch status {
        case 200..<300: return
        case 404: throw AppError.notFound
        case 429: throw AppError.rateLimited
        case 500...599: throw AppError.unavailable
        default: throw AppError.rejected(http: status, code: nil)
        }
    }
}
