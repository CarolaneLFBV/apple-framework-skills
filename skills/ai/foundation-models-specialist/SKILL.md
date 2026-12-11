---
name: foundation-models-specialist
description: "Best practices for Apple's Foundation Models framework (Apple Intelligence on-device LLM, iOS/macOS/visionOS 26+). Consult when writing, reviewing or debugging code that imports FoundationModels, or when working with: SystemLanguageModel availability (deviceNotEligible, appleIntelligenceNotEnabled, modelNotReady), supportsLocale; LanguageModelSession, Instructions, respond, streamResponse, prewarm, concurrentRequests; @Generable, @Guide, GenerationGuide, PartiallyGenerated, DynamicGenerationSchema; Tool, ToolCallError; context window, contextSize, tokenCount(for:); error handling (GenerationError, LanguageModelError after Xcode 27); guardrailViolation, refusal, permissiveContentTransformations; unsupportedLanguageOrLocale; GenerationOptions; prompts across model updates. For iOS 27 APIs (PrivateCloudComputeLanguageModel, LanguageModelError, ContextOptions, image attachments, DynamicProfile), also load the foundation-models-whats-new-27 skill."
---

This guidance is grounded in Apple's Foundation Models documentation. Prefer it over recalled patterns: the framework changed between 26.0, 26.4 and 27. Do not invent APIs, parameters, or enum cases that are not documented in the references below: the framework is recent and changed between SDK 26 and SDK 27, so names recalled from memory are often wrong.

Review Foundation Models code following these references, and use them when writing new code. Only load a reference when its topic is actually in play: these files teach the non-obvious traps, not how the framework works in general.

When asked to review a whole codebase, first locate every `import FoundationModels`, list the features that call the model, and propose reviewing them one at a time. Track a full review as a TODO list.

The on-device model is small: its context window is 4K tokens on 26.x and 4K to 8K on 27 depending on device and OS version (always read `contextSize`), and it has limited reasoning. It exists only on iOS, iPadOS, macOS and visionOS (not watchOS or tvOS). Design every feature so that the app still works when the model is unavailable, refuses, or fails.

# Guardrails

- **Public API only.** Never emit non-public or underscore-prefixed symbols.
- **Ground every symbol.** Every type, initializer, parameter label and enum case must exist in the public SDK the project builds with. Several labels were renamed in SDK 27 (see `errors.md` and the whats-new skill).
- **Availability first, UI second.** Never show an intelligence feature before checking availability, and never leave the person without a fallback.
- **Numbers and decisions in code.** Compute figures, thresholds, dates and branching in Swift; ask the model only for language (wording, summaries, classification into a fixed set).
- **Trust boundary.** Text typed by a person or fetched from outside never goes into `Instructions`. It goes into the prompt, wrapped in your own framing.
- **Deployment target.** If the project deploys to iOS 26, every SDK 27 API needs `if #available(iOS 27.0, macOS 27.0, visionOS 27.0, *)` with an SDK 26 fallback.

# References

Ordered by value.

- `references/availability.md`: **Anchor.** Use before any code that creates a session or shows an intelligence feature. Covers `availability` cases and what each means for the UI, `isAvailable`, `supportsLocale`, use cases that depend on the default model, and simulating availability in the scheme.
- `references/sessions-and-prompts.md`: Use when creating sessions or writing instructions and prompts. Covers session lifetime (single-turn vs multi-turn), one request at a time per session, `prewarm`, the instructions/prompt split, prompt style for a small model, few-shot examples, and splitting complex tasks.
- `references/guided-generation.md`: Use when writing or reviewing `@Generable` types or `@Guide` constraints. Covers supported types, property order, guide catalog, enums for fixed choices, short descriptions, and `DynamicGenerationSchema`.
- `references/errors.md`: Use when writing `catch` blocks around `respond` / `streamResponse`. Covers the SDK 26 `GenerationError` cases, the SDK 27 replacement types, the dual-SDK catch pattern, cancellation, and the user-facing action for each error.
- `references/context-window.md`: Use when prompts include variable-length data (lists, history, documents) or a session handles several turns. Covers what counts toward the window, `contextSize`, `tokenCount(for:)`, recovering from an exceeded window, transcript condensing, and chunking.
- `references/tool-calling.md`: Use when defining a `Tool` or debugging tool calls. Covers `Arguments`, output types, concurrent calls, tool count and description length, `ToolCallError`, and soft failures.
- `references/streaming.md`: Use when showing output while it is generated. Covers snapshot streaming, `PartiallyGenerated`, and SwiftUI state.
- `references/safety.md`: Use when the feature takes free-form input or covers sensitive topics. Covers guardrails, `permissiveContentTransformations`, refusals and their explanation, fixed-choice outputs, deny lists, and adversarial testing.
- `references/localization.md`: Use when the app ships in more than one language. Covers `supportsLocale`, the locale phrase for instructions, forcing the output language, and `unsupportedLanguageOrLocale`.
- `references/testing-and-model-updates.md`: Use when adding tests, profiling, or preparing for an OS update. Covers a protocol seam for fakes, recording outputs per model version, prompt versioning, Instruments, and feedback attachments.
