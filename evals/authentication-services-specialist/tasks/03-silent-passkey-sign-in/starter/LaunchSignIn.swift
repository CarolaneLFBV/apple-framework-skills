import AppKit
import AuthenticationServices

@MainActor
final class LaunchSignIn: NSObject {
    let window: NSWindow
    var fetchChallenge: () async throws -> Data = { Data() }
    var verify: (ASAuthorizationPlatformPublicKeyCredentialAssertion) -> Void = { _ in }
    var showSignInScreen: () -> Void = {}

    init(window: NSWindow) {
        self.window = window
    }

    func start() {
    }
}
