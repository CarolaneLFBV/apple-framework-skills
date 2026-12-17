import AuthenticationServices
import SwiftUI

struct ProviderSignInButton: View {
    /// Sends the authorization code (and PKCE verifier, if any) to our server.
    var exchange: (_ code: String, _ codeVerifier: String?) async -> Void = { _, _ in }

    var body: some View {
        Button("Continue with Example ID") {
        }
    }
}
