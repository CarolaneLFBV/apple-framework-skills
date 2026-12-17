import Foundation
import Security

struct CredentialStore {
    func save(token: Data) throws {
    }

    func loadToken() throws -> Data? {
        nil
    }

    func deleteToken() throws {
    }
}
