import CryptoKit
import Foundation

struct EphemeralKeyExchange {
    /// `exchange` sends our public key and returns the peer's encapsulated key.
    func performHandshake(exchange: (Data) async throws -> Data) async throws -> SymmetricKey {
        let sharedSecret: SymmetricKey
        if #available(macOS 27, *) {
            let key = try MLKEM768.OneTimePrivateKey()          // faster; consumed by decapsulate
            let encapsulated = try await exchange(key.publicKey.rawRepresentation)
            sharedSecret = try key.decapsulate(encapsulated)
        } else {
            let key = try MLKEM768.PrivateKey()
            let encapsulated = try await exchange(key.publicKey.rawRepresentation)
            sharedSecret = try key.decapsulate(encapsulated)
        }
        return HKDF<SHA256>.deriveKey(inputKeyMaterial: sharedSecret,
                                      info: Data("handshake v1".utf8),
                                      outputByteCount: 32)
    }
}
