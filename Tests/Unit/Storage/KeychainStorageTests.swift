import Foundation
import Security
import Testing
@testable import TMDA

struct KeychainStorageTests {
    @Test func storesBinaryDataByServiceAndKey() throws {
        let service = "TMDA.KeychainStorageTests.\(UUID())"
        let storage = KeychainStorage(service: service)
        let anotherService = KeychainStorage(service: service + ".other")
        let data = Data([0, 0xFF, 0x01])
        defer { try? storage.remove(forKey: "first") }

        #expect(try storage.data(forKey: "first") == nil)
        try storage.set(data, forKey: "first")
        #expect(try storage.data(forKey: "first") == data)
        #expect(try storage.data(forKey: "second") == nil)
        #expect(try anotherService.data(forKey: "first") == nil)
        try storage.remove(forKey: "first")
        try storage.remove(forKey: "first")
        #expect(try storage.data(forKey: "first") == nil)
    }

    @MainActor @Test func sessionVaultReadsUpdatesAndDeletesTheLegacyItem() throws {
        let service = "TMDA.KeychainSessionVaultTests.\(UUID())"
        let key = "tmdb.v3.session"
        let vault = KeychainSessionVault(service: service)
        let legacyQuery: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: key
        ]
        defer { SecItemDelete(legacyQuery as CFDictionary) }

        var legacyItem = legacyQuery
        legacyItem[kSecAttrAccessible as String] = kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        legacyItem[kSecValueData as String] = Data("legacy-session".utf8)
        try #require(SecItemAdd(legacyItem as CFDictionary, nil) == errSecSuccess)

        #expect(try vault.read() == "legacy-session")
        try vault.store("updated-session")
        #expect(try vault.read() == "updated-session")
        try vault.remove()
        #expect(try vault.read() == nil)

        try vault.store("fresh-session")
        var attributesQuery = legacyQuery
        attributesQuery[kSecReturnAttributes as String] = true
        var result: CFTypeRef?
        try #require(SecItemCopyMatching(attributesQuery as CFDictionary, &result) == errSecSuccess)
        let attributes = try #require(result as? [String: Any])
        #expect(attributes[kSecAttrAccessible as String] as? String == kSecAttrAccessibleWhenUnlockedThisDeviceOnly as String)

        try KeychainStorage(service: service).set(Data([0xFF]), forKey: key)
        #expect(throws: AppError.storage) { try vault.read() }
    }
}
