---
name: authentication-services-specialist
description: "Best practices for the AuthenticationServices framework on iOS, iPadOS, macOS, tvOS, watchOS and visionOS. Consult when writing, reviewing or debugging sign-up and sign-in code: passkeys (registration, assertion, AutoFill-assisted requests, account creation API), Sign in with Apple (credential state, revocation, server-side token validation), Password AutoFill and associated domains, ASWebAuthenticationSession for OAuth, credential provider extensions, or reporting credential changes to password managers. Covers: choosing a flow, ASAuthorizationController and the SwiftUI authorizationController and webAuthenticationSession environment values, error handling, Swift 6 isolation, ASCredentialDataManager (26.2, replacing ASCredentialUpdater), one-time codes for credential providers (27), testing and common failures."
---

This guidance is grounded in Apple's AuthenticationServices documentation and WWDC sessions (as of the Xcode 27.2 SDK) and production experience. Prefer it over recalled patterns, and do not invent APIs beyond those in the references. Check each symbol's availability against the deployment target: several APIs are 26.0, 26.2 or 27.0.

Security decisions belong on the server: the app collects credentials and hands them over; the server verifies challenges, signatures and tokens.

Review authentication code following these references, and use them when writing new code. Only load a reference when its topic is actually in play.

When asked to review a whole codebase, start with `choosing-a-flow.md`, then the reference for each flow the app uses. Track a full review as a TODO list.

Code samples in the references are independent: type and variable names differ between files.

# Guardrails

- **Public API only.**
- **Challenges come from the server**: one random, single-use challenge per request, generated and verified server-side. Never generate or verify a WebAuthn challenge in the app.
- **Never trust client-side results alone**: send identity tokens, authorization codes, attestations and assertions to the server and verify them there.
- **Associated domains are required** for passkeys and Password AutoFill (`webcredentials:`), and the `apple-app-site-association` file must list the app.
- **Handle cancellation silently**: `ASAuthorizationError.canceled` is a person's choice, not an error to show; after a `.preferImmediatelyAvailableCredentials` attempt it also means "no credential", so show your sign-in UI.
- **Never log credentials, tokens or codes.**
- **Check the destination platform**: iOS, iPadOS, Mac Catalyst, native macOS, visionOS, tvOS and watchOS differ. Several APIs exist on iOS, iPadOS, Mac Catalyst and visionOS but not on native macOS (for example `ASCredentialDataManager.save(password:for:title:anchor:)`), and passkeys aren't on watchOS. Exclude a missing API with `#if os(...)` / `targetEnvironment(macCatalyst)`: `#available` can't gate it.
- **UI on the main actor**: present requests from the main actor with a valid presentation anchor (window).

# References

Ordered by value.

- `references/choosing-a-flow.md`: **Anchor.** Use first. Covers which flow fits (passkeys, Sign in with Apple, passwords, web sessions), combining requests in one sheet, and the SwiftUI and UIKit/AppKit entry points.
- `references/passkeys.md`: Use for passkey registration and sign-in. Covers registration, assertion, AutoFill-assisted requests, the account creation API (26), automatic upgrades, and keeping password managers in sync.
- `references/sign-in-with-apple.md`: Use for Sign in with Apple. Covers the request, first-authorization-only data, credential state and revocation, and server validation.
- `references/passwords-and-autofill.md`: Use for password fields. Covers content types, password rules, associated domains, saving passwords, and one-time codes.
- `references/web-authentication-session.md`: Use for OAuth and third-party login. Covers `ASWebAuthenticationSession` and the SwiftUI environment value, callbacks, ephemeral sessions, and PKCE.
- `references/credential-providers.md`: Use when building a password manager. Covers the AutoFill credential provider extension, identity store, passkey requests, and one-time codes.
- `references/changes-in-26-and-27.md`: Use when targeting the 26.x and 27 SDKs. Covers new and deprecated APIs and known 27 issues.
- `references/testing-and-debugging.md`: Use when something fails. Covers environment setup, errors and their causes, and test strategies.
