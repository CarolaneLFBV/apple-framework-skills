# Error types

**SDK Version:** iOS, iPadOS, macOS, visionOS 27.0 and later. On watchOS 27, `LanguageModelError` and `LanguageModelSession.Error` exist but `SystemLanguageModel.Error` does not.

If the deployment target is below 27, the new types require availability gating, and `LanguageModelSession.GenerationError` must still be handled on 26 systems. See "Dual-SDK pattern" below.

SDK 27 splits the single SDK 26 error enum into three types and deprecates `LanguageModelSession.GenerationError`:

| Type | Covers | Cases |
| --- | --- | --- |
| `LanguageModelError` | Failures from any model (on-device, Private Cloud Compute, custom) | `contextSizeExceeded`, `rateLimited`, `refusal`, `timeout`, `guardrailViolation`, `unsupportedCapability`, `unsupportedTranscriptContent`, `unsupportedGenerationGuide`, `unsupportedLanguageOrLocale` |
| `SystemLanguageModel.Error` | The on-device model specifically | `assetsUnavailable` |
| `LanguageModelSession.Error` | Incorrect use of a session (not a model error) | `concurrentRequests`, `transcriptMutationWhileResponding` |

`LanguageModelError` is `@nonexhaustive`: always add a default branch. Private Cloud Compute adds its own `PrivateCloudComputeLanguageModel.Error` (see `private-cloud-compute.md`).

## Correspondence with `GenerationError`

Apple does not publish a case-by-case mapping. By name and documented meaning:

| SDK 26 `GenerationError` | SDK 27 |
| --- | --- |
| `exceededContextWindowSize` | `LanguageModelError.contextSizeExceeded` |
| `guardrailViolation` | `LanguageModelError.guardrailViolation` |
| `refusal` | `LanguageModelError.refusal` |
| `rateLimited` | `LanguageModelError.rateLimited` |
| `unsupportedGuide` | `LanguageModelError.unsupportedGenerationGuide` |
| `unsupportedLanguageOrLocale` | `LanguageModelError.unsupportedLanguageOrLocale` |
| `assetsUnavailable` | `SystemLanguageModel.Error.assetsUnavailable` |
| `concurrentRequests` | `LanguageModelSession.Error.concurrentRequests` |
| `decodingFailure` | No same-name case |
| — | New: `timeout`, `unsupportedCapability`, `unsupportedTranscriptContent`, `transcriptMutationWhileResponding` |

## Which type the app receives

- Built with **Xcode 26**: `GenerationError`, on every OS.
- Built with **Xcode 27**, running on **27**: the new types.
- Built with **Xcode 27**, running on **26**: `GenerationError`.

The Xcode 26 case is not documented for 27 systems; handle both branches whenever the deployment target includes 26.

## Dual-SDK pattern

This snippet targets iOS, iPadOS, macOS and visionOS. On watchOS and tvOS, `LanguageModelSession.GenerationError` and `SystemLanguageModel.Error` do not exist, and `LanguageModelSession.Error` does not exist on tvOS: in multiplatform targets, keep the platform guards shown below and add `watchOS 27.0, tvOS 27.0` to the availability lists.

```swift
do {
    let response = try await session.respond(to: prompt, generating: Recap.self)
    show(response.content)
} catch is CancellationError {
    return
} catch {
    if #available(iOS 27.0, macOS 27.0, watchOS 27.0, tvOS 27.0, visionOS 27.0, *) {
        handle27(error)
    } else {
        #if !os(watchOS) && !os(tvOS)
        handle26(error)
        #endif
    }
}

@available(iOS 27.0, macOS 27.0, watchOS 27.0, tvOS 27.0, visionOS 27.0, *)
func handle27(_ error: any Error) {
    switch error {
    case LanguageModelError.contextSizeExceeded:
        restartWithCondensedTranscript()
    case LanguageModelError.guardrailViolation:
        showCannotHelpMessage()
    #if !os(tvOS)
    case LanguageModelError.refusal(let refusal):
        showRefusal(refusal)                 // show refusal.explanation (see the specialist skill, safety.md)
    #else
    case LanguageModelError.refusal:
        showCannotHelpMessage()              // LanguageModelError.Refusal is not available on tvOS
    #endif
    case LanguageModelError.unsupportedLanguageOrLocale:
        showUnsupportedLanguage()
    case LanguageModelError.rateLimited, LanguageModelError.timeout:
        showTryAgainLater()
    #if !os(watchOS) && !os(tvOS)
    case SystemLanguageModel.Error.assetsUnavailable:
        showTemporarilyUnavailable()
    #endif
    #if !os(tvOS)
    case LanguageModelSession.Error.concurrentRequests,
         LanguageModelSession.Error.transcriptMutationWhileResponding:
        assertionFailure("Session misuse: \(error)")
        showFallback()
    #endif
    default:
        showFallback()
    }
}

#if !os(watchOS) && !os(tvOS)
// Not marked @available(iOS 27): referencing the deprecated type here avoids
// deprecation warnings that appear inside 27-only scopes.
func handle26(_ error: any Error) {
    guard let error = error as? LanguageModelSession.GenerationError else { return showFallback() }
    switch error {
    case .exceededContextWindowSize: restartWithCondensedTranscript()
    case .guardrailViolation: showCannotHelpMessage()
    case .refusal(let refusal, _): showRefusal(refusal)   // a second showRefusal overload taking GenerationError.Refusal
    case .unsupportedLanguageOrLocale: showUnsupportedLanguage()
    case .rateLimited: showTryAgainLater()
    case .assetsUnavailable: showTemporarilyUnavailable()
    case .concurrentRequests:
        assertionFailure("Session misuse: \(error)")
        showFallback()
    default: showFallback()
    }
}
#endif
```

## Trap: migrating the catch blocks in place

```swift
// ❌ Compiles with Xcode 27, but on iOS 26 devices the error is a GenerationError:
//    nothing matches and every failure falls through to the generic branch
} catch LanguageModelError.contextSizeExceeded {
    restartWithCondensedTranscript()
}
```

Keep the `GenerationError` path until the deployment target is 27.

## Errors you can construct in tests

Cases carry payload structs with public initializers, for example `LanguageModelError.Timeout(debugDescription: "…", metadata: [:])`, `LanguageModelError.RateLimited(resetDate: nil, debugDescription: "…", metadata: [:])` or `LanguageModelError.Refusal(explanation:debugDescription:metadata:)`. Fakes in tests can therefore throw real framework errors, and tests can check that each one reaches the right UI.
