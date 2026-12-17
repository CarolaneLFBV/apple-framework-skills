# Passwords and AutoFill

**SDK Version:** Content types `.username`, `.password`: iOS 11. `.newPassword`, `passwordRules`: iOS 12. `.oneTimeCode`: iOS 12. `ASAuthorizationPasswordProvider`: iOS 13, macOS 10.15. `ASAutoFillURLScope`: iOS, iPadOS, Mac Catalyst, macOS, visionOS 26.2. `ASCredentialDataManager.save(password:for:title:anchor:)` and SwiftUI `save(password:for:title:)`: iOS, iPadOS, Mac Catalyst, visionOS 26.2, **not native macOS**.

## Fields

```swift
TextField("Email", text: $email)
    .textContentType(.username)
    .keyboardType(.emailAddress)
    .textInputAutocapitalization(.never)
SecureField("Password", text: $password)
    .textContentType(.newPassword)      // .password on sign-in screens
```

- Sign-up: `.username` + `.newPassword`; sign-in: `.username` + `.password`; verification code: `.oneTimeCode`.
- Strong password suggestions need associated domains (`webcredentials:`) and both fields on the same screen.
- Describe your server's rules with `passwordRules` (UIKit `UITextInputPasswordRules(descriptor: "minlength: 12; required: lower; required: upper; required: digit;")`) so generated passwords are accepted.
- A one-time code sent by SMS or email is suggested above the keyboard when the field is `.oneTimeCode`; for domain-bound SMS codes, end the message with `@example.com #123456`.

## Saving passwords explicitly (26.2; iOS, iPadOS, Mac Catalyst, visionOS)

When the system can't detect a sign-up (custom fields, multi-step flows), save the credential to the person's preferred password manager:

```swift
#if !os(macOS) || targetEnvironment(macCatalyst)   // not available in native macOS apps
let scope = ASAutoFillURLScope(url: URL(string: "https://example.com")!)!
try await ASCredentialDataManager().save(
    password: ASPasswordCredential(user: email, password: password),
    for: scope, title: "Example", anchor: window)
#endif
```

The SwiftUI `credentialDataManager` environment value (not on Mac Catalyst) has the same method without `anchor`. The call can show UI; make it after the server confirmed the account. The scope's URL must be listed under `webcredentials:` in the app's associated domains (or the app must have the `com.apple.developer.web-browser` entitlement).

**Native macOS (AppKit or SwiftUI, not Catalyst)** has no explicit save API: rely on AutoFill detecting the sign-up. Give the fields their content types (`NSTextField.contentType = .username` and `.newPassword`, or `.textContentType` in SwiftUI), keep them in the same window, and submit the form in a way the system can observe (the window or sheet closes after a successful sign-up).

## Rules

- Prefer passkeys for new accounts; keep passwords working and upgrade them (`passkeys.md`).
- Never store passwords in `UserDefaults` or files; store session tokens in the keychain.
