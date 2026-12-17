import Foundation
import Security

struct KeychainStatusError: Error {
    let status: OSStatus
}

struct CredentialStore {
    private var baseQuery: [String: Any] {
        [kSecClass as String: kSecClassGenericPassword,
         kSecAttrService as String: "com.example.app",
         kSecAttrAccount as String: "api",
         kSecUseDataProtectionKeychain as String: true]   // the iOS-style keychain on macOS
    }

    func save(token: Data) throws {
        var status = SecItemUpdate(baseQuery as CFDictionary, [kSecValueData as String: token] as CFDictionary)
        if status == errSecItemNotFound {
            var add = baseQuery
            add[kSecValueData as String] = token
            add[kSecAttrAccessible as String] = kSecAttrAccessibleWhenUnlockedThisDeviceOnly
            status = SecItemAdd(add as CFDictionary, nil)
        }
        guard status == errSecSuccess else { throw KeychainStatusError(status: status) }
    }

    func loadToken() throws -> Data? {
        var query = baseQuery
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne
        var result: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        if status == errSecItemNotFound { return nil }
        guard status == errSecSuccess else { throw KeychainStatusError(status: status) }
        return result as? Data
    }

    func deleteToken() throws {
        let status = SecItemDelete(baseQuery as CFDictionary)
        guard status == errSecSuccess || status == errSecItemNotFound else { throw KeychainStatusError(status: status) }
    }
}
