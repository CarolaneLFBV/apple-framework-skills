# Safety

**SDK Version:** iOS, iPadOS, macOS, visionOS 26.0 and later

The on-device model runs guardrails on both the input and the output. They target categories such as self-harm, violence and adult content, and they throw rather than return a softened answer. Guardrails are a floor, not a complete safety design: the app needs its own layer.

## Rules

- **Prefer fixed outputs.** A `@Generable enum` or a `.anyOf` guide cannot produce harmful text. Free-form strings are the riskiest output.
- **Untrusted text stays out of `Instructions`.** See `sessions-and-prompts.md`.
- **Built-in prompt tripped a guardrail → rephrase the prompt.** Words that sound medical, violent or alarming can trip checks even in benign contexts. Test the prompt with real data and reword the triggering phrases.
- **Typed input tripped a guardrail → tell the person, offer another try.** Something like "This feature can't help with that request." No blame, no technical detail.
- **A role in the instructions reduces over-blocking.** "You are a study assistant for high-school biology" gives context to legitimate but sensitive vocabulary.
- **Add a deny list for your domain.** Check both input and output. Host it remotely if it must change without an app update.
- **Guardrails only cover supported languages.** Short phrases in an unsupported language inside supported text may pass unflagged.

## Refusals

With guided generation, a refusal throws (`GenerationError.refusal` on SDK 26 systems, `LanguageModelError.refusal` on SDK 27 systems). The refusal value can generate an explanation asynchronously; show it, or fall back to generic copy if that request also fails.

```swift
// SDK 27 systems; see errors.md for the dual-SDK pattern
} catch LanguageModelError.refusal(let refusal) {
    let reason = (try? await refusal.explanation.content) ?? "This request can't be completed."
    showMessage(reason)
}
```

With plain `String` output, a refusal comes back as normal text ("Sorry, I can't help with that"). You cannot reliably detect it with string matching: prefer guided generation when the result feeds logic, or ask a second session to classify the reply (a `@Generable` Bool "is this a refusal").

## Permissive content transformations

`SystemLanguageModel(guardrails: .permissiveContentTransformations)` relaxes the guardrail checks so that text transformations of sensitive source material (summarizing or rewriting a news article about violence, for example) do not throw `guardrailViolation`.

- It applies to **`String` output only**. Guided generation keeps the default guardrails.
- The model keeps a built-in safety layer and may still refuse.
- Use it only when the source text is legitimate for your audience, and document why.

## Testing

Before shipping, run the feature with nonsensical, vague, sensitive and controversial inputs, plus inputs that try to override instructions. Re-run the set after every OS update: the model and guardrails change with the OS. Report false positives or harmful output to Apple with `session.logFeedbackAttachment(sentiment:issues:desiredOutput:)` attached to a Feedback Assistant report.
