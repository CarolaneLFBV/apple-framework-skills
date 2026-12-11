# The LanguageModel protocol and capabilities

**SDK Version:** iOS, iPadOS, macOS, visionOS, watchOS 27.0 and later

In SDK 27, `LanguageModelSession` takes any model that conforms to `LanguageModel`: `SystemLanguageModel` (on-device), `PrivateCloudComputeLanguageModel` (server), or a custom provider. Code written against the session stays the same; what changes per model is what it can do.

## Capabilities

`capabilities` (a `LanguageModelCapabilities`) lists what a model supports. Documented values include `.guidedGeneration`, `.toolCalling` and `.reasoning`.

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
- **Read `contextSize` from the model in use.** Each model has its own window (on-device 4K, PCC 32K, custom providers vary). Size prompts per model, not with a global constant.
- **Write model-agnostic code against `some LanguageModel`.** Keep model choice in one place (a router or factory) so features do not branch on the concrete type.

## Variants of the on-device model

`SystemLanguageModel.default.variant` identifies the on-device model on 27 systems: `.core3` (AFM 3 Core) or `.coreAdvanced3` (AFM 3 Core Advanced), with a `displayName`. Each device has one on-device model; the app cannot choose it. Use the variant for logging, analytics and evaluation, not to enable features: check `capabilities` and `contextSize` instead.

## Custom providers

Adopting `LanguageModel` (with `LanguageModelExecutor` for generation) plugs another model, on-device or server, into the same session API. Apple's open-source `CoreAILanguageModel` (github.com/apple/coreai-models) and `MLXLanguageModel` (github.com/ml-explore/mlx-swift-lm) are starting points. A custom model is also a fallback when the person's device is not eligible for Apple Intelligence.
