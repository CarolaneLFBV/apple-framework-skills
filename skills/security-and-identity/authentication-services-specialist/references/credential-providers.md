# Credential provider extensions

**SDK Version:** `ASCredentialProviderViewController`: iOS 12, macOS 11. Passkey requests in providers: iOS 17, macOS 14. One-time code requests (`ASOneTimeCodeCredentialRequest`) and text insertion: iOS 18, macOS 15. `ASGeneratePasswordsRequest`: iOS, iPadOS, Mac Catalyst, visionOS 26.2. `ASDeliveredVerificationCodesManager`: iOS, iPadOS, Mac Catalyst, macOS, visionOS 27.

Only for apps that are password managers. An AutoFill credential provider extension supplies passwords, passkeys and codes to other apps and Safari.

## Setup

- Entitlement `com.apple.developer.authentication-services.autofill-credential-provider` on the app and the extension.
- Extension Info.plist `ASCredentialProviderExtensionCapabilities`: `ProvidesPasswords`, `ProvidesPasskeys`, `ProvidesOneTimeCodes`, `ProvidesTextToInsert` as needed.
- The person enables the provider in Settings › General › AutoFill & Passwords.

## Identity store

- Register identities (not secrets) with `ASCredentialIdentityStore.shared` (`saveCredentialIdentities(_:)`, `replaceCredentialIdentities(_:)`) so the system can show suggestions without launching the extension. Keep it in sync whenever the vault changes; check `getState` for `isEnabled` and `supportsIncrementalUpdates`.

## Requests

- `provideCredentialWithoutUserInteraction(for:)`: return the credential only if the vault is unlocked; otherwise cancel with `ASExtensionError.userInteractionRequired`.
- `prepareInterfaceToProvideCredential(for:)`: unlock (for example with LocalAuthentication), then complete.
- Complete with the matching method on `extensionContext`: `completeRequest(withSelectedCredential:)`, `completeAssertionRequest(using:)`, `completeRegistrationRequest(using:)`, `completeOneTimeCodeRequest(using:)`, or `cancelRequest(withError:)`.
- Always complete or cancel; an extension that never answers leaves the sheet hanging.

## Delivered one-time codes (27)

`ASDeliveredVerificationCodesManager` streams codes the system received (SMS, email) to an **enabled** credential provider, with the person's consent:

```swift
let manager = ASDeliveredVerificationCodesManager()
for try await code in try await manager.oneTimeCodes(preferredDuration: 120, anchor: window) {
    // offer the code, then mark it used
    try await manager.consumeOneTimeCode(code)
}
```

- Catch `ASDeliveredVerificationCodesManager.VerificationError` and switch on `.code`: `.appIsNotEnabledCredentialProvider` (ask the person to enable the provider), `.userPermissionDenied` (respect it, don't re-prompt in a loop), `.failed`.
- `preferredDuration` is a hint, not guaranteed: when the stream ends, restart it on demand rather than holding it open.

## Known 27 issue

An extension that calls `TKSmartCard.beginSession()` during a passkey request can deadlock on iOS 27 (reported by developers, FB24171032). Avoid smart-card sessions inside passkey request handling until it's fixed.
