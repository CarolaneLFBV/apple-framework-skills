# Sign in with Apple

**SDK Version:** `ASAuthorizationAppleIDProvider`: iOS 13, macOS 10.15, tvOS 13, watchOS 6, visionOS 1. SwiftUI `SignInWithAppleButton`: iOS 14, macOS 11, tvOS 14, watchOS 7, visionOS 1. Async `credentialState(forUserID:)`: iOS 15, macOS 12.

## Request

```swift
SignInWithAppleButton(.signIn) { request in
    request.requestedScopes = [.fullName, .email]
    request.nonce = hashedNonce        // SHA-256 of a random nonce your server also knows
} onCompletion: { result in
    switch result {
    case .success(let authorization):
        guard let credential = authorization.credential as? ASAuthorizationAppleIDCredential else { return }
        // Send identityToken, authorizationCode, user and, on first sign-in, fullName/email to the server.
        _ = credential
    case .failure(let error):
        if (error as? ASAuthorizationError)?.code == .canceled { return }
        // show a recoverable error
    }
}
.signInWithAppleButtonStyle(.black)
```

## Rules

- **Name and email arrive only on the first authorization.** Store them on the server right away; later sign-ins return `nil`.
- The email may be a private relay address: treat it as the account's real email (your mail must go through the relay with a registered domain).
- **The stable key is `credential.user`**, not the email.
- **Server validation**: verify `identityToken` (a JWT) against Apple's public keys: issuer `https://appleid.apple.com`, audience = your bundle ID (or Services ID on the web), not expired, nonce matches. Exchange `authorizationCode` on the server for refresh tokens; you need them to revoke on account deletion.
- **Account deletion**: apps that support account creation must let people delete their account, and with Sign in with Apple, revoke tokens with Apple's REST API.
- **Check credential state** at launch and on foreground: `try await ASAuthorizationAppleIDProvider().credentialState(forUserID:)` returns `.authorized`, `.revoked`, `.notFound` or `.transferred`; sign out on `.revoked` or `.notFound`; handle `.transferred` by migrating the user identifier on the server. Also observe `ASAuthorizationAppleIDProvider.credentialRevokedNotification`.
- Requires the Sign in with Apple capability (`com.apple.developer.applesignin` entitlement).
- Follow the button guidelines: use the system button, don't restyle it into another brand's look.
