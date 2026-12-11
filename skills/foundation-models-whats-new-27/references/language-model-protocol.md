# The LanguageModel protocol and capabilities

**SDK Version:** iOS, iPadOS, macOS, visionOS, watchOS, tvOS 27.0 and later (`SystemLanguageModel` itself: not on watchOS or tvOS)

In SDK 27, `LanguageModelSession` takes any model that conforms to `LanguageModel`: `SystemLanguageModel` (on-device), `PrivateCloudComputeLanguageModel` (server), or a custom provider. Code written against the session stays the same; what changes per model is what it can do.

## Capabilities

`capabilities` (a `LanguageModelCapabilities`) lists what a model supports. Documented values include `.guidedGeneration`, `.toolCalling`, `.reasoning` and `.vision` (image inputs in prompts).

```swift
func makeSession(model: some LanguageModel, instructions: String) throws -> LanguageModelSession {
    guard model.capabilities.contains(.guidedGeneration) else {
        throw FeatureError.structuredOutputUnavailable
    }
    return LanguageModelSession(model: model, instructions: instructions)
}
```

## Rules

- **Check capabilities before using a feature that depends on them.** Sending a `@Generable` request, tools or a reasoning level to a model without that capability throws `LanguageModelError.unsupportedCapability`.
- **`contextSize` is not part of the `LanguageModel` protocol.** It exists on the concrete `SystemLanguageModel` (4K to 8K on 27, depending on device and OS version) and `PrivateCloudComputeLanguageModel` (32K). Code written against `some LanguageModel` cannot read it: have your router or factory return the model together with its context size, and size prompts per model.
- **Check data support for custom models.** The protocol's `supportsDataAttachmentType(_:)` (`async throws`) tells you whether a model accepts a kind of attachment (images, for example) before you send one.
- **Write model-agnostic code against `some LanguageModel`.** Keep model choice in one place (a router or factory) so features do not branch on the concrete type.

## Variants of the on-device model

`SystemLanguageModel.default.variant` identifies the on-device model on 27 systems: `.core3` (AFM 3 Core) or `.coreAdvanced3` (AFM 3 Core Advanced), with a `displayName`. Each device has one on-device model; the app cannot choose it. Check `capabilities` and `contextSize` to enable features. Apple notes that features often work best when tuned to the model present, so selecting prompts and budgets per variant is legitimate; `Variant` is a struct, so a `switch` over it needs a `default` branch.

## Custom providers

Adopting `LanguageModel` (with `LanguageModelExecutor` for generation) plugs another model, on-device or server, into the same session API. Apple's open-source `CoreAILanguageModel` (github.com/apple/coreai-models) and `MLXLanguageModel` (github.com/ml-explore/mlx-swift-lm) are starting points. A custom model is also a fallback when the person's device is not eligible for Apple Intelligence.
