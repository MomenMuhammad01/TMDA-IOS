import Foundation

enum AppError: Error, Equatable {
    case missingConfiguration
    case offline
    case unavailable
    case invalidResponse
    case notFound
    case rateLimited
    case rejected(http: Int, code: Int?)
    case invalidCredentials
    case storage
}
