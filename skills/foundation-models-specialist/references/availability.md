# Model availability

**SDK Version:** iOS, iPadOS, macOS, visionOS 26.0 and later

The on-device model exists only on Apple Intelligence devices running iOS, iPadOS, macOS or visionOS (there is no on-device model on watchOS or tvOS), can be turned off on SDK 26 systems, and downloads its assets after an OS update. Availability is a runtime state, not a device constant: check it every time you decide whether to show an intelligence feature.

## Rules

- **Check `availability` before showing the feature, not when the request fails.** A button that leads to an error is worse than a feature that never appears.
- **Switch over every reason, with `@unknown default`.** Each reason calls for a different UI.
- **Check the locale too.** `availability == .available` does not mean the model speaks the person's language: also call `supportsLocale(_:)` (see `localization.md`).
- **Specialized use cases depend on the default model.** `SystemLanguageModel(useCase: .contentTagging)` is unavailable whenever `SystemLanguageModel.default` is unavailable. Check `.default` first.
- **Keep a non-AI path.** Every feature that calls the model needs a deterministic fallback: hide the feature, show static copy, or use a rule-based result.

## What each reason means

| `availability` | Cause | What the app shows |
| --- | --- | --- |
| `.available` | Ready | The feature |
| `.unavailable(.deviceNotEligible)` | Apple Intelligence is not available on this device right now (hardware, but also settings, storage, region or language can cause it) | The non-AI version of the feature. Do not promise a fix: the person may be able to resolve it in Settings or by freeing storage |
| `.unavailable(.appleIntelligenceNotEnabled)` | The person turned Apple Intelligence off (SDK 26 systems). | An explanation with instructions to turn it on in Settings (there is no public deep link to that pane) |
| `.unavailable(.modelNotReady)` | Assets are downloading or preparing. Resolves on its own. | "Temporarily unavailable, try again later" |
| `@unknown default` | Future reasons | Treat as temporarily unavailable |

On iOS/iPadOS/macOS/visionOS 27, Apple Intelligence is on by default and can no longer be turned off, so `appleIntelligenceNotEnabled` matters mainly for people still on 26.

```swift
import FoundationModels

enum AssistantState {
    case ready
    case unsupportedDevice
    case turnedOff
    case preparing
    case unsupportedLanguage
}

func assistantState(locale: Locale = .current) -> AssistantState {
    let model = SystemLanguageModel.default
    switch model.availability {
    case .available:
        return model.supportsLocale(locale) ? .ready : .unsupportedLanguage
    case .unavailable(.deviceNotEligible):
        return .unsupportedDevice
    case .unavailable(.appleIntelligenceNotEnabled):
        return .turnedOff
    case .unavailable(.modelNotReady):
        return .preparing
    @unknown default:
        return .preparing
    }
}
```

## Trap: checking once at launch

```swift
// ❌ Cached at launch: never updates after the model finishes downloading
let isAIEnabled = SystemLanguageModel.default.isAvailable
```

```swift
// ✅ Read when deciding what to show; SystemLanguageModel is Observable
struct SummaryButton: View {
    private let model = SystemLanguageModel.default

    var body: some View {
        if model.isAvailable {
            Button("Summarize") { /* … */ }
        }
    }
}
```

`modelNotReady` turns into `available` without any action from the person. A value captured at launch keeps the feature hidden for the whole session.

## Testing availability

In the scheme editor (Product › Scheme › Edit Scheme › Run › Options), **Simulated Apple Foundation Models Availability** forces an availability state. Run each state at least once before shipping: most crashes and dead ends in this area come from code paths that were never exercised.
