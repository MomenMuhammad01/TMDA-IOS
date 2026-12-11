import Foundation

struct HTTPRequest: Sendable {
    enum Method: String, Sendable {
        case get = "GET"
        case post = "POST"
        case put = "PUT"
        case patch = "PATCH"
        case delete = "DELETE"
        case head = "HEAD"
        case options = "OPTIONS"
    }

    let path: String
    var method: Method = .get
    var query: [URLQueryItem] = []
    var isPrivate = false
    var bypassCache = false

    init(_ path: String, method: Method = .get, query: [URLQueryItem] = [],
         isPrivate: Bool = false, bypassCache: Bool = false) {
        self.path = path
        self.method = method
        self.query = query
        self.isPrivate = isPrivate
        self.bypassCache = bypassCache
    }
}
