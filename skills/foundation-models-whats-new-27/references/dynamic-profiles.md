# Dynamic instructions and profiles

**SDK Version:** iOS, iPadOS, macOS, visionOS, watchOS 27.0 and later

SDK 26 sessions have fixed instructions and tools. SDK 27 adds sessions whose configuration follows app state:

- **`DynamicInstructions`**: a protocol with a `body` that declares instructions and tools. The body is re-evaluated before each model call, so the model always sees current app state. Session: `LanguageModelSession(model:dynamicInstructions:history:)`.
- **`LanguageModelSession.Profile`**: dynamic instructions plus session-level settings, through modifiers such as `.model(_:)`, `.temperature(_:)` and `.reasoningLevel(_:)`.
- **`LanguageModelSession.DynamicProfile`**: chooses which `Profile` is active with `if`/`else`. Exactly one profile is active at a time; when it changes, the next request uses the new model and options. Session: `LanguageModelSession(profile:history:)`.

```swift
Profile {
    Instructions("You help people brainstorm book ideas.")
    BookSearchTool()
}
.historyTransform { history in
    Array(history.suffix(20))          // Keep the window bounded
}
```

## Tool hooks

- `.onToolCall { call in … }` runs when the model invokes a tool. Throwing there cancels the request: the error propagates to the caller of `respond` / `streamResponse`. Use it to enforce access policies.
- `.onToolOutput { … }` runs when a tool returns.

```swift
Profile {
    FileAccessInstructions()
    ReadFileTool()
}
.onToolCall { call in
    guard accessPolicy.permits(call) else {
        throw AccessError.denied(call.toolName)
    }
}
```

## Shared state

`@SessionProperty` reads session properties (for example `@SessionProperty(\.history)`) from a `DynamicProfile`, `Profile`, `DynamicInstructions` or `Tool`. Declare custom shared values with `@SessionPropertyEntry` in an extension of `SessionPropertyValues`.

## Tool calling mode

`GenerationOptions.ToolCallingMode`:

- `.allowed` (default): the model may call tools.
- `.required`: the model must call at least one tool before answering.
- `.disallowed`: no tool calls; the model answers from its own knowledge.

With `.required`, define an exit: throw from a tool, or switch the mode after the first call. Otherwise the model keeps calling tools.

```swift
.toolCallingMode(toolCalls < 1 ? .required : .allowed)
.onToolCall { _ in toolCalls += 1 }
```

## Transcript on errors

`transcriptErrorHandlingPolicy` controls what happens to the transcript when a request fails: roll back to the last valid state (the default behavior described for tool errors) or keep it, in which case the last entry may be partially generated. Modifying the transcript while a request runs throws `LanguageModelSession.Error.transcriptMutationWhileResponding`.

## When to use profiles

Use a profile when one conversation moves through phases that need different tools, models or rules (planning, then searching, then writing). For independent single-turn features, separate plain sessions remain simpler.
