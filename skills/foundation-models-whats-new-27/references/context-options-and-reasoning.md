# ContextOptions and reasoning

**SDK Version:** iOS, iPadOS, macOS, visionOS, watchOS, tvOS 27.0 and later

`ContextOptions` configures what goes into the prompt for one request. It is passed to the `respond` / `streamResponse` overloads that take `contextOptions:` (they also accept `metadata:`).

```swift
let response = try await session.respond(
    to: prompt,
    generating: Analysis.self,
    contextOptions: ContextOptions(includeSchemaInPrompt: true, reasoningLevel: .moderate)
)
```

- `includeSchemaInPrompt: Bool?`: whether the schema is injected into the prompt to bias the model.
- `reasoningLevel: ContextOptions.ReasoningLevel?`: how much reasoning the model may output before answering: `.light`, `.moderate`, `.deep`, or `.custom(String)` for model-specific levels (an exhaustive `switch` must handle it).

## Rules

- **Reasoning needs a model that supports it.** The on-device model does not reason; PCC does. Check `model.capabilities.contains(.reasoning)` first (see `language-model-protocol.md`).
- **Start with `.moderate`.** Use `.light` for quick answers and `.deep` only for analysis with many competing constraints: deeper reasoning is slower.
- **Reasoning consumes context.** The reasoning tokens count toward the window even though they are not part of the response content. Budget for them.
- **Reasoning is for debugging, not display.** Reasoning segments appear in the transcript (`Transcript` entries of kind reasoning) but not in `response.content`. Do not show them as the answer.
- **Declare the level in your own type.** If the app also runs on 26, model the level as your own enum and convert it inside `if #available`, so feature definitions do not need availability checks.

```swift
enum AnalysisDepth { case quick, standard, thorough }

@available(iOS 27.0, macOS 27.0, visionOS 27.0, *)
extension AnalysisDepth {
    var reasoningLevel: ContextOptions.ReasoningLevel {
        switch self {
        case .quick: .light
        case .standard: .moderate
        case .thorough: .deep
        }
    }
}
```
