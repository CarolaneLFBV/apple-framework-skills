---
name: foundation-models-whats-new-27
description: "New Foundation Models APIs, behaviors and deprecations in iOS/iPadOS/macOS/visionOS 27 (AFM 3 models; Foundation Models on watchOS/tvOS 27). Consult when adopting or asked about: PrivateCloudComputeLanguageModel (private-cloud-compute entitlement, quotaUsage, limitIncreaseSuggestion, quotaLimitReached, networkFailure, on-device fallback); LanguageModelError (contextSizeExceeded, refusal, timeout, unsupportedCapability), SystemLanguageModel.Error, LanguageModelSession.Error, or 'GenerationError is deprecated' warnings after moving to Xcode 27; ContextOptions and reasoningLevel (light, moderate, deep); LanguageModel protocol, LanguageModelCapabilities, SystemLanguageModel.Variant; image prompts with Attachment, ImageReference, OCRTool, BarcodeReaderTool; DynamicInstructions, Profile, DynamicProfile, @SessionProperty, ToolCallingMode; samplingMode; 'what's new in Foundation Models in iOS 27'. Also load the foundation-models-specialist skill for version-independent best practices."
---

This guidance is grounded in Apple's Foundation Models documentation for SDK 27. Prefer it over recalled patterns. Do not invent APIs or parameters that are not documented in the references below: these APIs are new, and names recalled from earlier SDKs are often wrong.

Before writing or modifying code that uses an SDK 27 Foundation Models API, read the matching reference. Several APIs have close-sounding names across SDKs (`GenerationError` vs `LanguageModelError`, `sampling` vs `samplingMode`, `exceededContextWindowSize` vs `contextSizeExceeded`); the wrong one either fails to compile or never matches at runtime.

For any project that still deploys to iOS 26, the APIs below need `if #available(iOS 27.0, macOS 27.0, visionOS 27.0, *)` (add `watchOS 27.0, tvOS 27.0` in multiplatform targets) and an SDK 26 path, except the three-argument `GenerationOptions(samplingMode:temperature:maximumResponseTokens:)`, which is back-deployed to 26.0 (the variant with `toolCallingMode:` is 27.0 only). Check the deployment target before writing code.

**watchOS and tvOS have no on-device model.** `SystemLanguageModel` and `SystemLanguageModel.Error` exist only on iOS, iPadOS, macOS and visionOS. On watchOS 27, Foundation Models means Private Cloud Compute (with a paired iPhone that has Apple Intelligence, a network connection and quota) or a custom `LanguageModel`; on tvOS 27, only a custom `LanguageModel`. In multiplatform code, wrap every `SystemLanguageModel` reference in `#if !os(watchOS) && !os(tvOS)`.

After moving a project to Xcode 27, always consult `references/error-types.md` before changing any `catch` block: replacing `GenerationError` with the new types breaks error handling on iOS 26 systems.

# References

- `references/error-types.md`: **Anchor.** Use when touching any `catch` around a Foundation Models call, or when Xcode 27 warns that `GenerationError` is deprecated. Covers the three new error types, the case-by-case correspondence with `GenerationError`, and the dual-SDK pattern.
- `references/private-cloud-compute.md`: Use when adopting `PrivateCloudComputeLanguageModel`. Covers the managed entitlement (and the crash without it), availability, the 32K context, daily quota and its UI, PCC errors, and falling back on device.
- `references/language-model-protocol.md`: Use when choosing between models at runtime or plugging in another model. Covers `LanguageModel`, `capabilities`, `unsupportedCapability`, `SystemLanguageModel.Variant`, and per-model `contextSize`.
- `references/context-options-and-reasoning.md`: Use when requesting reasoning or controlling schema injection per request. Covers `ContextOptions`, reasoning levels, and their context cost.
- `references/image-prompts.md`: Use when sending images to the model. Covers `Attachment`, supported image sources, orientation, labels, `ImageReference` in tools, `OCRTool` and `BarcodeReaderTool`.
- `references/dynamic-profiles.md`: Use for sessions whose instructions, tools or model change with app state. Covers `DynamicInstructions`, `Profile`, `DynamicProfile`, tool hooks, `@SessionProperty`, and `ToolCallingMode`.
- `references/model-and-platform-changes.md`: Use when updating an app to iOS 27 or reviewing behavior changes. Covers the new on-device models and their context sizes, Apple Intelligence on by default, what watchOS and tvOS actually offer, `samplingMode`, session usage, and tooling updates.
