import CommonCrypto
import CryptoKit
import Foundation
import Security

enum VaultError: Error {
    case locked
    case keyDerivationFailed
}

final class NotesVault {
    /// Persisted by the app between launches. Not secret.
    var storedSalt: Data?
    private var key: SymmetricKey?

    func unlock(password: String) throws {
        let salt = try storedSalt ?? Self.randomSalt()
        storedSalt = salt
        key = try Self.deriveKey(password: password, salt: salt)
    }

    func encrypt(_ plaintext: Data) throws -> Data {
        guard let key else { throw VaultError.locked }
        return try AES.GCM.seal(plaintext, using: key).combined!
    }

    func decrypt(_ ciphertext: Data) throws -> Data {
        guard let key else { throw VaultError.locked }
        return try AES.GCM.open(AES.GCM.SealedBox(combined: ciphertext), using: key)
    }

    private static func randomSalt() throws -> Data {
        var bytes = [UInt8](repeating: 0, count: 16)
        guard SecRandomCopyBytes(kSecRandomDefault, bytes.count, &bytes) == errSecSuccess else {
            throw VaultError.keyDerivationFailed
        }
        return Data(bytes)
    }

    /// PBKDF2-HMAC-SHA256: slow and salted, unlike HKDF or a plain hash.
    private static func deriveKey(password: String, salt: Data) throws -> SymmetricKey {
        let passwordBytes = Array(password.utf8).map { Int8(bitPattern: $0) }
        let saltBytes = [UInt8](salt)
        var derived = [UInt8](repeating: 0, count: 32)
        let status = CCKeyDerivationPBKDF(
            CCPBKDFAlgorithm(kCCPBKDF2),
            passwordBytes, passwordBytes.count,
            saltBytes, saltBytes.count,
            CCPseudoRandomAlgorithm(kCCPRFHmacAlgSHA256),
            600_000,
            &derived, derived.count)
        guard status == Int32(kCCSuccess) else { throw VaultError.keyDerivationFailed }
        return SymmetricKey(data: derived)
    }
}
