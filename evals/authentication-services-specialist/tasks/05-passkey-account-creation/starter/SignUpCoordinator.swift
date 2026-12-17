import AppKit
import AuthenticationServices

@MainActor
final class SignUpCoordinator: NSObject {
    let window: NSWindow
    var fetchRegistrationOptions: () async throws -> (challenge: Data, userID: Data) = { (Data(), Data()) }
    /// Sends the new passkey and the contact details the person chose to the server.
    var completeSignUp: (_ registration: ASAuthorizationPlatformPublicKeyCredentialRegistration,
                         _ email: String?, _ phoneNumber: String?, _ name: PersonNameComponents?) async -> Void = { _, _, _, _ in }
    var signInWithApple: () -> Void = {}
    var showSignUpForm: () -> Void = {}

    init(window: NSWindow) {
        self.window = window
    }

    func signUp() {
    }
}
