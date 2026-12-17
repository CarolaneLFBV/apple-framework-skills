# Passkeys

**SDK Version:** Registration and assertion: iOS 15, Mac Catalyst 15, macOS 12, tvOS 16, visionOS 1 (not watchOS). `performAutoFillAssistedRequests()`: iOS 16, visionOS 1. Conditional registration (automatic upgrade, `requestStyle: .conditional`): iOS 18, macOS 15, visionOS 2. Account creation API (`ASAuthorizationAccountCreationProvider`): iOS, iPadOS, Mac Catalyst, macOS, visionOS 26. `ASCredentialDataManager`: 26.2 (replaces `ASCredentialUpdater`, deprecated in 26.2).

## Requirements

- Associated Domains capability with `webcredentials:example.com`, and an `apple-app-site-association` file at `https://example.com/.well-known/apple-app-site-association` listing the app's App ID under `webcredentials`.
- The relying party identifier is the domain (`"example.com"`), the same one the website uses.
- A WebAuthn server: it issues challenges and verifies registrations and assertions.

## Registration

```swift
let provider = ASAuthorizationPlatformPublicKeyCredentialProvider(relyingPartyIdentifier: "example.com")
let request = provider.createCredentialRegistrationRequest(
    challenge: challenge,          // from the server, single use
    name: "jane@example.com",      // shown in the passkey list
    userID: userID)                // stable opaque ID from the server, not an email
// perform with ASAuthorizationController or the SwiftUI authorizationController
```

Send `rawClientDataJSON`, `rawAttestationObject` and `credentialID` of the `ASAuthorizationPlatformPublicKeyCredentialRegistration` to the server.

## Sign-in

- **Modal**: `createCredentialAssertionRequest(challenge:)`, alone or with password and Apple ID requests (`choosing-a-flow.md`).
- **AutoFill-assisted**: keep a username field with `.textContentType(.username)` (UIKit `textContentType = .username`), and call `controller.performAutoFillAssistedRequests()` when the sign-in screen appears; passkeys show in the QuickType bar. Cancel it (`controller.cancel()`, iOS 16) before starting a modal request.
- Use `allowedCredentials` only when you already know the account; otherwise leave it empty so the person picks.

## Account creation (26)

One system sheet creates the account and the passkey:

```swift
let provider = ASAuthorizationAccountCreationProvider()
let request = provider.createPlatformPublicKeyCredentialRegistrationRequest(
    acceptedContactIdentifiers: [.email, .phoneNumber],
    shouldRequestName: true,
    relyingPartyIdentifier: "example.com",
    challenge: challenge,
    userID: userID)
```

- The result credential is `ASAuthorizationAccountCreationPlatformPublicKeyCredential`: `contactIdentifier: ASContactIdentifier` (switch over `.email(ASEmailIdentifier)` / `.phoneNumber(ASPhoneNumberIdentifier)`), `name: PersonNameComponents?`, and `credentialRegistration: ASAuthorizationPlatformPublicKeyCredentialRegistration`. Send `credentialRegistration.rawClientDataJSON`, `.rawAttestationObject` and `.credentialID` to the server.
- Handle each error: `.deviceNotConfiguredForPasskeyCreation` (no passcode, for example) and `.canceled` → show your own sign-up form; `.preferSignInWithApple` (returned only if the app supports Sign in with Apple: the person already has a Sign in with Apple account for it) → start a Sign in with Apple request instead (`sign-in-with-apple.md`), to avoid a duplicate account.
- In SwiftUI, unwrap the result with `if case .passkeyAccountCreation(let account) = result`.
- Requires associated domains like any passkey request.

## Upgrading password accounts

- After a successful password sign-in, make a conditional registration request (`createCredentialRegistrationRequest(challenge:name:userID:requestStyle: .conditional)`, iOS 18), only when the account has no passkey yet, with a fresh server challenge and `name` = the username just used. The system creates a passkey without UI when it can and fails quietly otherwise: ignore that error. On success, send the registration to the server like any registration.

## Keeping password managers in sync (26.2)

Report account changes with `ASCredentialDataManager` (SwiftUI: `@Environment(\.credentialDataManager) private var credentialDataManager`, type `CredentialDataManager`, 26.2; the environment value isn't on Mac Catalyst, use `ASCredentialDataManager` there):

```swift
let manager = ASCredentialDataManager()
try await manager.reportPublicKeyCredentialUpdate(relyingPartyIdentifier: "example.com",
                                                  userHandle: userID, newName: "new@example.com")
try await manager.reportAllAcceptedPublicKeyCredentials(relyingPartyIdentifier: "example.com",
                                                        userHandle: userID, acceptedCredentialIDs: validIDs)
try await manager.reportUnknownPublicKeyCredential(relyingPartyIdentifier: "example.com", credentialID: staleID)
try await manager.reportUnusedPasswordCredential(domain: "example.com", userName: "jane")
```

- Call `reportUnusedPasswordCredential` only once the server no longer accepts a password for that account. Call `reportUnknownPublicKeyCredential` when the server rejects an assertion for an unknown credential ID, and `reportAllAcceptedPublicKeyCredentials` after sign-in or after a passkey is revoked.
- Success means the call was well formed, not that a password manager acted (privacy).
- On 26.0 and 26.1, the same methods exist on `ASCredentialUpdater` (deprecated in 26.2): gate with `#available`.
- Report an empty accepted list when an account is deleted.
