---
name: foundation-models-whats-new-27
description: "New Foundation Models APIs, behaviors and deprecations in iOS/iPadOS/macOS/visionOS/watchOS 27. Consult when adopting or asked about: PrivateCloudComputeLanguageModel (private-cloud-compute entitlement, quotaUsage, limitIncreaseSuggestion, quotaLimitReached, networkFailure, on-device fallback); LanguageModelError (contextSizeExceeded, refusal, timeout, unsupportedCapability), SystemLanguageModel.Error, LanguageModelSession.Error, or 'GenerationError is deprecated' warnings after moving to Xcode 27; ContextOptions and reasoningLevel (light, moderate, deep); LanguageModel protocol, LanguageModelCapabilities, SystemLanguageModel.Variant; image prompts with Attachment, ImageReference, OCRTool, BarcodeReaderTool; DynamicInstructions, Profile, DynamicProfile, @SessionProperty, ToolCallingMode; samplingMode; 'what's new in Foundation Models in iOS 27'. For version-independent best practices, use the foundation-models-specialist skill instead."
---

This guidance is grounded in Apple's Foundation Models documentation for SDK 27. When it conflicts with what you think you know, follow this guidance. Do not invent APIs or parameters that are not documented in the references below: these APIs are new, and names recalled from earlier SDKs are often wrong.

Before writing or modifying code that uses an SDK 27 Foundation Models API, read the matching reference. Several APIs have close-sounding names across SDKs (`GenerationError` vs `LanguageModelError`, `sampling` vs `samplingMode`, `exceededContextWindowSize` vs `contextSizeExceeded`); the wrong one either fails to compile or never matches at runtime.

For any project that still deploys to iOS 26, every API below needs `if #available(iOS 27.0, macOS 27.0, visionOS 27.0, *)` (add `watchOS 27.0` where relevant) and an SDK 26 path. Check the deployment target before writing code.

After moving a project to Xcode 27, always consult `references/error-types.md` before changing any `catch` block: replacing `GenerationError` with the new types breaks error handling on iOS 26 systems.

# References

- `references/error-types.md`: **Anchor.** Use when touching any `catch` around a Foundation Models call, or when Xcode 27 warns that `GenerationError` is deprecated. Covers the three new error types, the case-by-case correspondence with `GenerationError`, and the dual-SDK pattern.
- `references/private-cloud-compute.md`: Use when adopting `PrivateCloudComputeLanguageModel`. Covers the managed entitlement (and the crash without it), availability, the 32K context, daily quota and its UI, PCC errors, and falling back on device.
- `references/language-model-protocol.md`: Use when choosing between models at runtime or plugging in another model. Covers `LanguageModel`, `capabilities`, `unsupportedCapability`, `SystemLanguageModel.Variant`, and per-model `contextSize`.
- `references/context-options-and-reasoning.md`: Use when requesting reasoning or controlling schema injection per request. Covers `ContextOptions`, reasoning levels, and their context cost.
- `references/image-prompts.md`: Use when sending images to the model. Covers `Attachment`, supported image sources, orientation, labels, `ImageReference` in tools, `OCRTool` and `BarcodeReaderTool`.
- `references/dynamic-profiles.md`: Use for sessions whose instructions, tools or model change with app state. Covers `DynamicInstructions`, `Profile`, `DynamicProfile`, tool hooks, `@SessionProperty`, and `ToolCallingMode`.
- `references/model-and-platform-changes.md`: Use when updating an app to iOS 27 or reviewing behavior changes. Covers the new on-device model, Apple Intelligence on by default, watchOS and tvOS availability, `samplingMode`, session usage, and tooling updates.
