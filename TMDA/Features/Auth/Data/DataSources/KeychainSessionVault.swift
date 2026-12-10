import Foundation
import Security

@MainActor
protocol SessionVault: Sendable {
    func read() throws -> String?
    func store(_ sessionID: String) throws
    func remove() throws
}

struct KeychainSessionVault: SessionVault {
    private var query: [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: Bundle.main.bundleIdentifier ?? "TMDA",
            kSecAttrAccount as String: "tmdb.v3.session"
        ]
    }

    func read() throws -> String? {
        var request = query
        request[kSecReturnData as String] = true
        request[kSecMatchLimit as String] = kSecMatchLimitOne
        var value: CFTypeRef?
        let status = SecItemCopyMatching(request as CFDictionary, &value)
        if status == errSecItemNotFound { return nil }
        guard status == errSecSuccess, let data = value as? Data,
              let session = String(data: data, encoding: .utf8)?.nonBlank else {
            throw AppError.storage
        }
        return session
    }

    func store(_ sessionID: String) throws {
        let data = Data(sessionID.utf8)
        let attributes = [kSecValueData as String: data]
        let result = SecItemUpdate(query as CFDictionary, attributes as CFDictionary)
        if result == errSecSuccess { return }
        guard result == errSecItemNotFound else { throw AppError.storage }

        var request = query
        request[kSecValueData as String] = data
        request[kSecAttrAccessible as String] = kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        guard SecItemAdd(request as CFDictionary, nil) == errSecSuccess else { throw AppError.storage }
    }

    func remove() throws {
        let status = SecItemDelete(query as CFDictionary)
        guard status == errSecSuccess || status == errSecItemNotFound else { throw AppError.storage }
    }
}
