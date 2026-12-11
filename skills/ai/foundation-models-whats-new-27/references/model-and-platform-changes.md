# Model and platform changes in 27

**SDK Version:** iOS, iPadOS, macOS, visionOS 27.0 and later, unless noted

## A new on-device model

Updating to 27 replaces the on-device model. There are now two on-device models, one per device (AFM 3 Core, `.core3`, and AFM 3 Core Advanced, `.coreAdvanced3`; see `language-model-protocol.md`). They follow instructions more closely and handle complex requests better, but the same prompt can produce different output.

Context sizes differ too: 4K to 8K on device depending on the device and OS version. Always read `SystemLanguageModel.default.contextSize`.

Before shipping on 27:

1. Run your recorded evaluation set on 27 and compare with the 26 outputs.
2. Version any prompt that needs changes, per OS version and, where it matters, per variant (see the foundation-models-specialist skill, `testing-and-model-updates.md`). Apple's Evaluations framework is the recommended tool for prompt and safety evaluation.

## Apple Intelligence on by default

On 27 systems, Apple Intelligence is on by default and can no longer be turned off. `appleIntelligenceNotEnabled` remains possible on 26 systems: keep handling it while you support them.

## New platforms

The framework's session and option types exist on watchOS 27 and tvOS 27, but **neither has an on-device model**:

- **watchOS 27:** `PrivateCloudComputeLanguageModel` only, when the watch is paired with an iPhone that has Apple Intelligence, has a network connection and has quota left. There is no on-device fallback: design the feature to degrade without the model. A custom `LanguageModel` is the other option.
- **tvOS 27:** no Apple model; only a custom `LanguageModel`.

`SystemLanguageModel`, `SystemLanguageModel.Error`, `LanguageModelSession.GenerationError` and `OCRTool` are unavailable on watchOS (`BarcodeReaderTool` is available). Wrap them in `#if !os(watchOS) && !os(tvOS)`.

## Transcript entries

`Transcript.Entry` is `@nonexhaustive` and gained cases in SDK 27 (`.reasoning`, `.data`). Any `switch` over transcript entries (chat UIs, transcript inspectors) needs `@unknown default`.

## API renames and additions

- **`samplingMode`** replaces `sampling` in `GenerationOptions` (`init(samplingMode:temperature:maximumResponseTokens:)`); `sampling` and `init(sampling:…)` are deprecated. The new initializer is back-deployed to 26.0: with Xcode 27 use it everywhere, without an availability check.
- **`GenerationOptions(samplingMode:temperature:maximumResponseTokens:toolCallingMode:)`** adds the tool calling mode (see `dynamic-profiles.md`). Unlike the three-argument initializer, this one is **27.0 only** (not back-deployed, not on tvOS): gate it.
- **`session.usage`** (`LanguageModelSession.Usage`) reports accumulated token usage across the session's responses. Use it to log real consumption against your budget. `LanguageModelSession.Usage` is available from 27.0 (including watchOS and tvOS); it reports total, input and output token counts.
- **Error types**: see `error-types.md`.

## Tooling

- The **Foundation Models instrument** shows latency, prompts sent, model output, tool calls and token usage.
- Apple's open-source **foundation-models-utilities** (github.com/apple/foundation-models-utilities) collects building blocks for experimenting with LLM practices.
