# Errors

**SDK Version:** iOS, iPadOS, macOS, visionOS 26.0 and later

Error types changed between SDKs:

- **Built with Xcode 26:** every generation error is a `LanguageModelSession.GenerationError`.
- **Built with Xcode 27:** `GenerationError` is deprecated. On iOS 27 and later systems the framework throws `LanguageModelError` (model errors), `SystemLanguageModel.Error` (on-device assets) and `LanguageModelSession.Error` (session misuse). On iOS 26 systems the app still receives `GenerationError`.

So an app built with Xcode 27 that deploys to iOS 26 must handle **both**: the new types inside `if #available`, `GenerationError` otherwise. The SDK 27 types are detailed in the foundation-models-whats-new-27 skill (`references/error-types.md`).

## SDK 26 cases (`LanguageModelSession.GenerationError`)

| Case | Meaning | What to do |
| --- | --- | --- |
| `exceededContextWindowSize` | Transcript too long | New session with a condensed transcript, or chunk the input (see `context-window.md`) |
| `guardrailViolation` | Safety check tripped on input or output | Built-in prompt: rephrase it. Typed input: tell the person the feature cannot handle that input |
| `refusal` | The model declined (guided generation) | Show the refusal explanation, offer another try (see `safety.md`) |
| `unsupportedLanguageOrLocale` | Input or requested output language not supported | Explain, offer the non-AI path |
| `decodingFailure` | Output could not be decoded into the `@Generable` type | Retry once; simplify the type if it recurs |
| `unsupportedGuide` | A guide pattern the model cannot honor | Fix the `@Guide`; this is a developer error |
| `assetsUnavailable` | Model assets missing | Treat as temporarily unavailable |
| `rateLimited` | Too many requests (e.g. from the background) | Back off; do not loop |
| `concurrentRequests` | Second request on a busy session | Developer error: serialize or use another session |

## Dual-SDK catch pattern

```swift
do {
    let result = try await session.respond(to: prompt, generating: Recap.self)
    show(result.content)
} catch is CancellationError {
    return                                   // The person left: show nothing, start nothing
} catch {
    if #available(iOS 27.0, macOS 27.0, visionOS 27.0, *) {
        handleModern(error)                  // LanguageModelError, SystemLanguageModel.Error, LanguageModelSession.Error
    } else if let error = error as? LanguageModelSession.GenerationError {
        handleLegacy(error)
    } else {
        showFallback()
    }
}
```

Keep the `GenerationError` branch outside any `@available(iOS 27, *)` scope: on SDK 27 the type is deprecated and referencing it inside a 27-only scope produces warnings.

## Rules

- **Cancellation is not a failure.** Never retry, fall back or show an error after `CancellationError`. A cancelled request must not start another generation.
- **Retry only what can succeed.** `decodingFailure` and `rateLimited` can succeed on retry (once, with backoff). `guardrailViolation`, `unsupportedLanguageOrLocale` and `unsupportedGuide` will fail again with the same input.
- **Every catch ends in a usable screen.** Map each error to a fallback the person can act on; never leave a spinner or an empty view.
- **Do not show `debugDescription` to people.** It is for logs.
- **Developer errors fail loudly in debug.** `concurrentRequests` and `unsupportedGuide` mean the code is wrong: `assertionFailure` in debug, fallback in release.
