# Model and platform changes in 27

**SDK Version:** iOS, iPadOS, macOS, visionOS 27.0 and later, unless noted

## A new on-device model

Updating to 27 replaces the on-device model (AFM 3: `.core3` or `.coreAdvanced3`, see `language-model-protocol.md`). It follows instructions more closely and handles complex requests better, but the same prompt can produce different output. Before shipping on 27:

1. Run your recorded evaluation set on 27 and compare with the 26 outputs.
2. Version any prompt that needs changes (see the foundation-models-specialist skill, `testing-and-model-updates.md`).

## Apple Intelligence on by default

On 27 systems, Apple Intelligence is on by default and can no longer be turned off. `appleIntelligenceNotEnabled` remains possible on 26 systems: keep handling it while you support them.

## New platforms

Foundation Models is available on watchOS 27. `LanguageModelSession` and `GenerationOptions` also list tvOS 27. Check availability per type for these platforms, and remember that context and latency budgets matter even more on watch.

## API renames and additions

- **`samplingMode`** replaces `sampling` in `GenerationOptions` (`init(samplingMode:temperature:maximumResponseTokens:)`); `sampling` and `init(sampling:…)` are deprecated.
- **`GenerationOptions(samplingMode:temperature:maximumResponseTokens:toolCallingMode:)`** adds the tool calling mode (see `dynamic-profiles.md`).
- **`session.usage`** (`LanguageModelSession.Usage`) reports accumulated token usage across the session's responses. Use it to log real consumption against your budget. Its per-member availability is not stated in the documentation: let the compiler confirm it for your deployment target.
- **Error types**: see `error-types.md`.

## Tooling

- The **Foundation Models instrument** shows latency, prompts sent, model output, tool calls and token usage.
- Apple's open-source **foundation-models-utilities** (github.com/apple/foundation-models-utilities) collects building blocks for experimenting with LLM practices.
