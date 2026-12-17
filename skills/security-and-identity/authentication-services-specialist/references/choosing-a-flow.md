# Choosing a flow

**SDK Version:** `ASAuthorizationController`: iOS 13, macOS 10.15, tvOS 13, watchOS 6, visionOS 1. SwiftUI `authorizationController` environment value: iOS 16.4, macOS 13.3, tvOS 16.4, watchOS 9.4, visionOS 1. Passkeys (`ASAuthorizationPlatformPublicKeyCredentialProvider`): iOS 15, Mac Catalyst 15, macOS 12, tvOS 16, visionOS 1 (not watchOS).

| Need | Use |
| --- | --- |
| Account on your own service, best security | Passkeys (`passkeys.md`), with the account creation API for sign-up (26) |
| Fast sign-up without a form, privacy-preserving email | Sign in with Apple (`sign-in-with-apple.md`) |
| Existing password accounts | Password AutoFill (`passwords-and-autofill.md`) and passkey upgrades |
| Sign in with a third-party identity provider (OAuth/OIDC) | `ASWebAuthenticationSession` (`web-authentication-session.md`) |
| You are building a password manager | Credential provider extension (`credential-providers.md`) |

## One sheet for every credential type

Put all the request types your service supports in one controller, so the system shows whatever the device has:

```swift
import AuthenticationServices

@MainActor
final class SignInCoordinator: NSObject, ASAuthorizationControllerDelegate,
                               ASAuthorizationControllerPresentationContextProviding {
    private let window: ASPresentationAnchor

    init(window: ASPresentationAnchor) { self.window = window }

    func signIn(challenge: Data, hashedNonce: String) {   // both from your server, single use
        let passkeys = ASAuthorizationPlatformPublicKeyCredentialProvider(relyingPartyIdentifier: "example.com")
        let appleID = ASAuthorizationAppleIDProvider().createRequest()
        appleID.requestedScopes = [.fullName, .email]   // this sheet can create an account; harmless on later sign-ins
        appleID.nonce = hashedNonce                       // SHA-256 of a single-use nonce from your server
        let requests: [ASAuthorizationRequest] = [
            passkeys.createCredentialAssertionRequest(challenge: challenge),
            ASAuthorizationPasswordProvider().createRequest(),
            appleID,
        ]
        let controller = ASAuthorizationController(authorizationRequests: requests)
        controller.delegate = self
        controller.presentationContextProvider = self
        controller.performRequests()
    }

    func presentationAnchor(for controller: ASAuthorizationController) -> ASPresentationAnchor { window }

    func authorizationController(controller: ASAuthorizationController,
                                 didCompleteWithAuthorization authorization: ASAuthorization) {
        switch authorization.credential {
        case let passkey as ASAuthorizationPlatformPublicKeyCredentialAssertion:
            _ = passkey      // send rawClientDataJSON, rawAuthenticatorData, signature, credentialID, userID to the server
        case let password as ASPasswordCredential:
            _ = password     // send user and password to the server
        case let appleID as ASAuthorizationAppleIDCredential:
            _ = appleID      // send identityToken and authorizationCode to the server
        default:
            break
        }
    }

    func authorizationController(controller: ASAuthorizationController, didCompleteWithError error: any Error) {
        if (error as? ASAuthorizationError)?.code == .canceled { return }   // the person dismissed the sheet
        // show a recoverable error
    }
}
```

## SwiftUI

Use the `authorizationController` environment value instead of a delegate:

```swift
struct SignInView: View {
    @Environment(\.authorizationController) private var authorizationController
    let challenge: Data

    var body: some View {
        Button("Sign In") {
            Task {
                let provider = ASAuthorizationPlatformPublicKeyCredentialProvider(relyingPartyIdentifier: "example.com")
                do {
                    let result = try await authorizationController.performRequest(
                        provider.createCredentialAssertionRequest(challenge: challenge))
                    if case .passkeyAssertion(let assertion) = result {
                        _ = assertion   // verify on the server
                    }
                } catch ASAuthorizationError.canceled {
                    // nothing to show
                } catch {
                    // show a recoverable error
                }
            }
        }
    }
}
```

## Rules

- Keep the controller (or coordinator) alive until a delegate method is called.
- With `performRequests(options: .preferImmediatelyAvailableCredentials)` (iOS 16), the system shows nothing when the device has no credential and fails with `.canceled`, the same code as a dismissal (by design, for privacy). After that silent attempt, treat `.canceled` as "show your normal sign-in or sign-up screen", without an error message.
- Always request `[.fullName, .email]` on Apple ID requests in a sheet that can create an account; omit them only with `.preferImmediatelyAvailableCredentials` (existing accounts only).
- The sample coordinator isn't for watchOS (no presentation context provider there).
- Present only after the window exists; on macOS and iPad, return the window that triggered the request.
