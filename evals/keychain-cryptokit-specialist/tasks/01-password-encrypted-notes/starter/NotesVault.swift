import CryptoKit
import Foundation

enum VaultError: Error {
    case locked
}

final class NotesVault {
    /// Persisted by the app between launches. Not secret.
    var storedSalt: Data?
    private var key: SymmetricKey?

    func unlock(password: String) throws {
    }

    func encrypt(_ plaintext: Data) throws -> Data {
        throw VaultError.locked
    }

    func decrypt(_ ciphertext: Data) throws -> Data {
        throw VaultError.locked
    }
}
