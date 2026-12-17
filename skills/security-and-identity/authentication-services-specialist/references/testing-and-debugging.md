# Testing and debugging

**SDK Version:** Developer mode for associated domains: iOS 14, macOS 11.

## Setup checks

- **Associated domains**: the AASA file must be served over HTTPS without redirects, as `application/json`, at `/.well-known/apple-app-site-association`. Apple's CDN caches it; during development, use `webcredentials:example.com?mode=developer` with Associated Domains Development enabled on the device (Settings › Developer).
- **Passkeys** need a device with a passcode and iCloud Keychain (or another enabled password manager); the Simulator supports them with a signed-in Apple Account.
- **Sign in with Apple** needs the capability on the App ID and a provisioning profile that includes it.

## Errors

| Symptom | Likely cause |
| --- | --- |
| `ASAuthorizationError.canceled` right away, no sheet | No credential with `.preferImmediatelyAvailableCredentials` (by design: show your sign-in UI), or the person dismissed it; check AASA if it happens on every request |
| `.failed` with "application is not associated with domain" | AASA missing, wrong App ID (Team ID prefix), not yet fetched, or relying party ID doesn't match the domain |
| `.notHandled` | No provider could handle the requests (for example an empty request list) |
| `.notInteractive` | The request needed UI that couldn't be shown (app not active, no valid presentation anchor) |
| `.matchedExcludedCredential` (iOS 18) | Registration with `excludedCredentials` that the device already has: the account already has a passkey here |
| Sign in with Apple returns `nil` name and email | Not the first authorization: read them from your server |
| "Sign Up Not Completed" on a new App ID | Capability or Services configuration not propagated; developers report this on newly created App IDs (Apple Developer Forums) |
| Web session callback never fires | Callback scheme or `.https` host/path doesn't match the redirect, or the session was deallocated |

## Tests

- Keep authorization code behind a protocol so view models can be tested with fake results (success, `.canceled`, `.failed`).
- Test the server's verification with recorded WebAuthn fixtures; the app side can't be unit-tested against real passkeys.
- Test on a device with and without passkeys, with iCloud Keychain off, and with a third-party password manager enabled.
