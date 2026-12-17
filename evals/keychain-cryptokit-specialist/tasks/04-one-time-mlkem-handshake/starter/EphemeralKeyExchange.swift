import CryptoKit
import Foundation

struct EphemeralKeyExchange {
    /// `exchange` sends our public key and returns the peer's encapsulated key.
    func performHandshake(exchange: (Data) async throws -> Data) async throws -> SymmetricKey {
        SymmetricKey(size: .bits256)
    }
}
