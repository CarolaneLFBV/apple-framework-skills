# Changes in the 26.x and 27 SDKs

**SDK Version:** as listed per item.

## 26.0 (iOS, iPadOS, Mac Catalyst, macOS, visionOS)

- **Account creation API**: `ASAuthorizationAccountCreationProvider`, `ASAuthorizationAccountCreationPlatformPublicKeyCredentialRequest`, `ASAuthorizationAccountCreationPlatformPublicKeyCredential`, `ASContactIdentifierRequest` (`passkeys.md`).
- **`ASCredentialUpdater`** for reporting credential changes (deprecated in 26.2).
- **Credential import and export**: `ASCredentialImportManager`, `ASCredentialExportManager` (password managers moving data with the Credential Exchange Format).

## 26.2

- **`ASCredentialDataManager`** and the SwiftUI `CredentialDataManager` replace `ASCredentialUpdater`, and add `save(password:for:title:anchor:)` (SwiftUI: without `anchor`; iOS, iPadOS, Mac Catalyst and visionOS only, not native macOS) to save a password to the preferred password manager. `ASAutoFillURLScope` describes where it applies.
- **`ASGeneratePasswordsRequest`**, **`ASGeneratedPassword`** and **`ASSavePasswordRequest`** for credential providers that generate and save passwords (iOS, iPadOS, Mac Catalyst, visionOS).

## 27.0

- **`ASDeliveredVerificationCodesManager`** and its SwiftUI counterpart **`DeliveredVerificationCodesManager`** (`@MainActor`, `oneTimeCodes(preferredDuration:)` without `anchor`): enabled credential providers stream delivered one-time codes (`credential-providers.md`).
- No new app-side passkey, Sign in with Apple or AutoFill API is documented for 27.0 at the time of writing.

## Known 27 issues (reported by developers)

- `ASWebAuthenticationSession` no longer holds a form submission while the "Save Password?" prompt is shown (`web-authentication-session.md`).
- Credential provider extensions can deadlock on `TKSmartCard.beginSession()` during passkey requests (`credential-providers.md`).
