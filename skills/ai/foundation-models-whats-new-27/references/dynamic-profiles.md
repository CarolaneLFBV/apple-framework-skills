# Dynamic instructions and profiles

**SDK Version:** iOS, iPadOS, macOS, visionOS, watchOS 27.0 and later (`DynamicProfile` and `Profile` also exist on tvOS 27, but `onToolCall` and `@SessionProperty` do not)

SDK 26 sessions have fixed instructions and tools. SDK 27 adds sessions whose configuration follows app state:

- **`DynamicInstructions`**: a protocol with a `body` that declares instructions and tools. The body is re-evaluated before each model call, so the model always sees current app state. **The trust boundary still applies:** only developer-authored text goes in the body. Interpolating user content (note titles, a `ForEach` over user data, an `Attachment` from the person) puts it in instructions, which outrank the prompt: that is a prompt-injection path. Put user data in the prompt. Session: `LanguageModelSession(model:dynamicInstructions:history:)`.
- **`LanguageModelSession.Profile`**: dynamic instructions plus session-level settings, through modifiers such as `.model(_:)`, `.temperature(_:)` and `.reasoningLevel(_:)`.
- **`LanguageModelSession.DynamicProfile`**: chooses which `Profile` is active with `if`/`else`. Exactly one profile is active at a time; when it changes, the next request uses the new model and options. Session: `LanguageModelSession(profile:history:)`.

```swift
Profile {
    Instructions("You help people brainstorm book ideas.")
    BookSearchTool()
}
.historyTransform { history in
    Array(history.suffix(20))          // Bounds the entry count, not tokens; a suffix can start with an orphaned tool output or reasoning entry: trim at a turn boundary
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

With `.required`, define an exit: throw from a tool, or switch the mode after the first call. Otherwise the model keeps calling tools. A session property like the counter below lives for the whole session: reset it at the start of each request if the rule is per request.

```swift
extension SessionPropertyValues {
    @SessionPropertyEntry var toolCallCount: Int = 0
}

struct ResearchProfile: LanguageModelSession.DynamicProfile {
    @SessionProperty(\.toolCallCount) var toolCallCount

    var body: some LanguageModelSession.DynamicProfile {
        Profile {
            Instructions("Answer using the search tool.")
            SearchTool()
        }
        .toolCallingMode(toolCallCount < 1 ? .required : .allowed)
        .onToolCall { toolCallCount += 1 }
    }
}
```

## Transcript on errors

`transcriptErrorHandlingPolicy` controls what happens to the transcript when a request fails: `.revertTranscript` rolls back to the state before the request, `.preserveTranscript` keeps it, in which case the last entry may be partially generated. `historyTransform` only changes what the model sees; it does not modify the stored transcript. Modifying the transcript while a request runs throws `LanguageModelSession.Error.transcriptMutationWhileResponding`.

## When to use profiles

Use a profile when one conversation moves through phases that need different tools, models or rules (planning, then searching, then writing). For independent single-turn features, separate plain sessions remain simpler.
