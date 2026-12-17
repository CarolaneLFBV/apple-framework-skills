import AppKit
import AuthenticationServices

@MainActor
final class SignUpCoordinator: NSObject, ASAuthorizationControllerDelegate,
                               ASAuthorizationControllerPresentationContextProviding {
    let window: NSWindow
    var fetchRegistrationOptions: () async throws -> (challenge: Data, userID: Data) = { (Data(), Data()) }
    /// Sends the new passkey and the contact details the person chose to the server.
    var completeSignUp: (_ registration: ASAuthorizationPlatformPublicKeyCredentialRegistration,
                         _ email: String?, _ phoneNumber: String?, _ name: PersonNameComponents?) async -> Void = { _, _, _, _ in }
    var signInWithApple: () -> Void = {}
    var showSignUpForm: () -> Void = {}
    private var controller: ASAuthorizationController?

    init(window: NSWindow) {
        self.window = window
    }

    func signUp() {
        Task {
            guard let options = try? await fetchRegistrationOptions() else {
                showSignUpForm()
                return
            }
            let request = ASAuthorizationAccountCreationProvider().createPlatformPublicKeyCredentialRegistrationRequest(
                acceptedContactIdentifiers: [.email, .phoneNumber],
                shouldRequestName: true,
                relyingPartyIdentifier: "example.com",
                challenge: options.challenge,
                userID: options.userID)
            let controller = ASAuthorizationController(authorizationRequests: [request])
            controller.delegate = self
            controller.presentationContextProvider = self
            self.controller = controller
            controller.performRequests()
        }
    }

    func presentationAnchor(for controller: ASAuthorizationController) -> ASPresentationAnchor {
        window
    }

    func authorizationController(controller: ASAuthorizationController,
                                 didCompleteWithAuthorization authorization: ASAuthorization) {
        self.controller = nil
        guard let account = authorization.credential as? ASAuthorizationAccountCreationPlatformPublicKeyCredential else {
            showSignUpForm()
            return
        }
        var email: String?
        var phoneNumber: String?
        switch account.contactIdentifier {
        case .email(let identifier): email = identifier.value
        case .phoneNumber(let identifier): phoneNumber = identifier.value
        @unknown default: break
        }
        let registration = account.credentialRegistration
        let name = account.name
        Task { await completeSignUp(registration, email, phoneNumber, name) }
    }

    func authorizationController(controller: ASAuthorizationController, didCompleteWithError error: any Error) {
        self.controller = nil
        switch (error as? ASAuthorizationError)?.code {
        case .preferSignInWithApple?:
            signInWithApple()          // the person already has a Sign in with Apple account for this app
        default:
            showSignUpForm()           // .deviceNotConfiguredForPasskeyCreation, .canceled, other failures
        }
    }
}
