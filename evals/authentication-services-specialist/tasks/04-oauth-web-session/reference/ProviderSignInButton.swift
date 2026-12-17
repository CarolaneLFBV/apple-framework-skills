import AuthenticationServices
import CryptoKit
import Security
import SwiftUI

struct ProviderSignInButton: View {
    /// Sends the authorization code (and PKCE verifier, if any) to our server.
    var exchange: (_ code: String, _ codeVerifier: String?) async -> Void = { _, _ in }
    @Environment(\.webAuthenticationSession) private var webAuthenticationSession

    var body: some View {
        Button("Continue with Example ID") {
            Task { await signIn() }
        }
    }

    private func signIn() async {
        let verifier = Self.randomURLSafeString()
        let state = Self.randomURLSafeString()
        let challenge = Self.base64URL(Data(SHA256.hash(data: Data(verifier.utf8))))
        var components = URLComponents(string: "https://id.example.com/authorize")!
        components.queryItems = [
            URLQueryItem(name: "response_type", value: "code"),
            URLQueryItem(name: "client_id", value: "app"),
            URLQueryItem(name: "redirect_uri", value: "https://app.example.com/oauth/callback"),
            URLQueryItem(name: "code_challenge", value: challenge),
            URLQueryItem(name: "code_challenge_method", value: "S256"),
            URLQueryItem(name: "state", value: state),
        ]
        do {
            let callbackURL = try await webAuthenticationSession.authenticate(
                using: components.url!,
                callback: .https(host: "app.example.com", path: "/oauth/callback"),
                preferredBrowserSession: .ephemeral,
                additionalHeaderFields: [:])
            let items = URLComponents(url: callbackURL, resolvingAgainstBaseURL: false)?.queryItems ?? []
            guard items.first(where: { $0.name == "state" })?.value == state,
                  let code = items.first(where: { $0.name == "code" })?.value else { return }
            await exchange(code, verifier)
        } catch {
            // Canceled or failed: stay on the sign-in screen.
        }
    }

    private static func randomURLSafeString() -> String {
        var bytes = [UInt8](repeating: 0, count: 32)
        _ = SecRandomCopyBytes(kSecRandomDefault, bytes.count, &bytes)
        return base64URL(Data(bytes))
    }

    private static func base64URL(_ data: Data) -> String {
        data.base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
    }
}
