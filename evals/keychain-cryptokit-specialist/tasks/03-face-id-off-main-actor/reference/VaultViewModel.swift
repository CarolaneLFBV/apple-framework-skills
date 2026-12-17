import Foundation
import LocalAuthentication
import Security

final class VaultViewModel {
    var secret: Data?
    var errorMessage: String?

    func unlock() async {
        do {
            secret = try await Self.readSecret()
        } catch {
            errorMessage = "Couldn't unlock the vault."
        }
    }

    /// SecItemCopyMatching blocks while the prompt is shown: run it on the concurrent pool,
    /// never on the main actor (default isolation would otherwise keep it there).
    @concurrent
    private static func readSecret() async throws -> Data {
        let context = LAContext()
        context.localizedReason = "Unlock your vault"
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: "com.example.vault",
            kSecAttrAccount as String: "main",
            kSecUseDataProtectionKeychain as String: true,
            kSecUseAuthenticationContext as String: context,
            kSecReturnData as String: true,
        ]
        var result: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        guard status == errSecSuccess, let data = result as? Data else {
            throw NSError(domain: NSOSStatusErrorDomain, code: Int(status))
        }
        return data
    }
}
