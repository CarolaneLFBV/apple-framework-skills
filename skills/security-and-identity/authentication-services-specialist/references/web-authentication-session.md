# Web authentication session

**SDK Version:** `ASWebAuthenticationSession`: iOS 12, macOS 10.15, watchOS 6.2, visionOS 1. `Callback` (`.https(host:path:)`, `.customScheme(_:)`) and `init(url:callback:completionHandler:)`: iOS 17.4, macOS 14.4, visionOS 1.1. SwiftUI `webAuthenticationSession` environment value: iOS 16.4, macOS 13.3, watchOS 9.4, visionOS 1. `additionalHeaderFields`: iOS 17.4, macOS 14.4.

Use it for OAuth 2.0 / OpenID Connect with a third-party identity provider. Never use a `WKWebView` for sign-in: the page could read the password, and providers block embedded web views.

```swift
struct ProviderSignInButton: View {
    @Environment(\.webAuthenticationSession) private var webAuthenticationSession

    var body: some View {
        Button("Continue with Example ID") {
            Task {
                do {
                    // iOS 17.4 / macOS 14.4; on 16.4–17.3 use authenticate(using:callbackURLScheme:preferredBrowserSession:)
                    let callbackURL = try await webAuthenticationSession.authenticate(
                        using: authorizationURL,                       // includes state and PKCE code_challenge
                        callback: .https(host: "app.example.com", path: "/oauth/callback"),
                        preferredBrowserSession: .ephemeral,
                        additionalHeaderFields: [:])
                    // Check `state`, then send the code to your server, which exchanges it with the code_verifier.
                    _ = callbackURL
                } catch let error as ASWebAuthenticationSessionError where error.code == .canceledLogin {
                    // the person closed the sheet
                } catch {
                    // show a recoverable error
                }
            }
        }
    }
}
```

## Rules

- **Use PKCE and `state`** on every request; verify `state` on return.
- **Prefer `.https` callbacks** (17.4) with associated domains: custom URL schemes can be claimed by other apps.
- `.ephemeral` (UIKit: `prefersEphemeralWebBrowserSession = true`) doesn't share cookies with Safari and skips the "wants to use … to sign in" prompt; use it unless single sign-on with the browser is the point.
- UIKit/AppKit: keep a strong reference to the session, set `presentationContextProvider`, and call `start()` on the main actor.
- **iOS 27.0–27.2 report** (Apple Developer Forums): a session no longer holds a form submission while the "Save Password?" prompt is shown, so the redirect closes the session before the person can tap Save and the password isn't saved. Workaround: show an intermediate confirmation page before redirecting to the callback, or, for native sign-up on iOS, iPadOS, Mac Catalyst or visionOS, save explicitly with `ASCredentialDataManager.save(password:for:title:anchor:)` (26.2; not available on native macOS).
