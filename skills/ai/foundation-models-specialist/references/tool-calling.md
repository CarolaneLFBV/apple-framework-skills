# Tool calling

**SDK Version:** iOS, iPadOS, macOS, visionOS 26.0 and later

A `Tool` lets the model fetch data or perform an action from your app during a request. The model decides when to call it and with which arguments; your code runs the call and returns the result into the transcript.

## Anatomy

```swift
struct FindEventsTool: Tool {
    let name = "findEvents"
    let description = "Finds the person's calendar events for a day."

    @Generable
    struct Arguments {
        @Guide(description: "Day in ISO 8601 format, e.g. 2026-03-14", .pattern(/\d{4}-\d{2}-\d{2}/))
        var day: String
    }

    let store: EventStore

    func call(arguments: Arguments) async throws -> String {
        let events = try await store.events(onISODay: arguments.day)
        guard !events.isEmpty else { return "No events on \(arguments.day)." }
        return events.map { "\($0.start): \($0.title)" }.joined(separator: "\n")
    }
}

let session = LanguageModelSession(
    tools: [FindEventsTool(store: store)],
    instructions: "You help the person plan their day. Use findEvents to check their calendar."
)
```

- `Arguments` is a `@Generable` type, so guides constrain what the model can pass.
- `call(arguments:)` may return a `String`, a `GeneratedContent`, or any `@Generable` type.
- Tools passed at session creation stay available for every later request in that session.

## Rules

- **Short `name` and `description`.** They are sent with every request and count toward the context window.
- **Three to five tools per request at most.** More tools means more tokens and worse tool choice. Give each feature its own session with only its tools.
- **Tools are `Sendable`.** The `Tool` protocol requires it: every stored property (the `store` above) must be `Sendable` under Swift 6.
- **`call` must be safe to run concurrently.** The model can call the same tool several times in parallel, or several tools at once. Protect shared state (actor, or `Sendable` immutable data).
- **Return compact text.** The output goes back into the context window. Return only the fields the model needs, already formatted.
- **Soft failures as text, hard failures as errors.** If the data is just missing, return a short string such as "No events on that day." so the model can continue. Throw only when the whole request should fail.
- **Tools never decide on irreversible actions alone.** A tool that sends, deletes or pays must require confirmation in the app's UI, not just a model decision.

## Errors from tools

When `call` throws, the session throws `LanguageModelSession.ToolCallError`, which carries the failing `tool` and the `underlyingError`. Match on the underlying error to choose the UI:

```swift
do {
    let answer = try await session.respond(to: "What's on my schedule tomorrow?")
    show(answer.content)
} catch let error as LanguageModelSession.ToolCallError {
    logger.error("Tool \(error.tool.name) failed: \(String(describing: error.underlyingError), privacy: .public)")
    showFallback()
}
```

## Inspecting calls

`session.transcript` records every tool call (tool name and arguments) and every tool output. Read it in debug builds or tests to check that the model called the right tool with the right arguments, and how many times.
