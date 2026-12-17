import AppKit
import AuthenticationServices

@MainActor
final class LaunchSignIn: NSObject, ASAuthorizationControllerDelegate,
                          ASAuthorizationControllerPresentationContextProviding {
    let window: NSWindow
    var fetchChallenge: () async throws -> Data = { Data() }
    var verify: (ASAuthorizationPlatformPublicKeyCredentialAssertion) -> Void = { _ in }
    var showSignInScreen: () -> Void = {}
    private var controller: ASAuthorizationController?

    init(window: NSWindow) {
        self.window = window
    }

    func start() {
        Task {
            guard let challenge = try? await fetchChallenge() else {
                showSignInScreen()
                return
            }
            let provider = ASAuthorizationPlatformPublicKeyCredentialProvider(relyingPartyIdentifier: "example.com")
            let controller = ASAuthorizationController(
                authorizationRequests: [provider.createCredentialAssertionRequest(challenge: challenge)])
            controller.delegate = self
            controller.presentationContextProvider = self
            self.controller = controller
            controller.performRequests(options: .preferImmediatelyAvailableCredentials)
        }
    }

    func presentationAnchor(for controller: ASAuthorizationController) -> ASPresentationAnchor {
        window
    }

    func authorizationController(controller: ASAuthorizationController,
                                 didCompleteWithAuthorization authorization: ASAuthorization) {
        self.controller = nil
        if let assertion = authorization.credential as? ASAuthorizationPlatformPublicKeyCredentialAssertion {
            verify(assertion)
        } else {
            showSignInScreen()
        }
    }

    func authorizationController(controller: ASAuthorizationController, didCompleteWithError error: any Error) {
        self.controller = nil
        // With preferImmediatelyAvailableCredentials, .canceled also means "no passkey on this device":
        // every error, including .canceled, leads to the regular sign-in screen, without an error message.
        showSignInScreen()
    }
}
