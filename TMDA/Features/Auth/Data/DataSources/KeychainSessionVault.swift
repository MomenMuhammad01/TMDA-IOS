import Foundation

@MainActor
protocol SessionVault: Sendable {
    func read() throws -> String?
    func store(_ sessionID: String) throws
    func remove() throws
}

struct KeychainSessionVault: SessionVault {
    private let storage: KeychainStorage
    private let key = "tmdb.v3.session"

    init(service: String = Bundle.main.bundleIdentifier ?? "TMDA") {
        storage = KeychainStorage(service: service)
    }

    func read() throws -> String? {
        do {
            guard let data = try storage.data(forKey: key) else { return nil }
            guard let session = String(data: data, encoding: .utf8)?.nonBlank else { throw AppError.storage }
            return session
        } catch {
            throw AppError.storage
        }
    }

    func store(_ sessionID: String) throws {
        do {
            try storage.set(Data(sessionID.utf8), forKey: key)
        } catch {
            throw AppError.storage
        }
    }

    func remove() throws {
        do {
            try storage.remove(forKey: key)
        } catch {
            throw AppError.storage
        }
    }
}
