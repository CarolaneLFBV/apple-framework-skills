# Context window

**SDK Version:** iOS, iPadOS, macOS, visionOS 26.0 and later. `contextSize` and `tokenCount(for:)`: 26.4 and later.

The on-device model has a context window of 4,096 tokens **per session**. Everything counts: instructions, every prompt, every response, tool definitions, tool inputs and outputs, and the `@Generable` schemas sent with each request. When the transcript reaches the limit, the session throws and accepts no further request.

## Rules

- **Budget before you build the prompt.** Any prompt that includes variable-length data (a list, history, a document) needs a cap on that data.
- **Do not hard-code 4,096.** The window can vary even between devices running the same model version, and other models have other sizes. Read `model.contextSize` (26.4+) when you need the number.
- **Measure, do not guess, when you can.** On 26.4+, `tokenCount(for:)` measures instructions, a prompt, a schema, tools or transcript entries. Below 26.4, estimate conservatively: about 3 to 4 characters per token for Latin-script languages, about 1 character per token for Chinese, Japanese, Korean and Vietnamese.
- **Leave room for the response.** The output is in the same window. Reserve its size (schema + expected text) before filling the prompt.
- **Keep tools few and short.** Three to five tools per request at most; every tool description is sent with every request.

```swift
// 26.4+: measure before sending
let model = SystemLanguageModel.default
let instructions = Instructions("You write two-sentence summaries of notes.")
let budget = model.contextSize / 2                        // leave half for schema + response
let used = try await model.tokenCount(for: instructions)
    + model.tokenCount(for: Prompt { noteText })
guard used <= budget else { return try await summarizeInChunks(noteText) }
```

## Recovering from an exceeded window

The error is `GenerationError.exceededContextWindowSize` on SDK 26 systems and `LanguageModelError.contextSizeExceeded` on SDK 27 systems (see `errors.md`). The session is then unusable. Two options:

1. **Start a new session with a condensed transcript.** Keep what matters, usually the first entry (instructions) and the last entries (latest context), and rebuild with `LanguageModelSession(transcript:)`.
2. **Summarize, then continue.** Ask a separate session to summarize the old transcript, and start the new session with the summary in its instructions.

```swift
func condensed(_ session: LanguageModelSession) -> LanguageModelSession {
    let entries = session.transcript
    let kept = [entries.first, entries.last].compactMap { $0 }
    let next = LanguageModelSession(transcript: Transcript(entries: kept))
    next.prewarm()
    return next
}
```

## Long inputs: chunking

For a document larger than the window: split it into chunks, summarize each chunk in its own session, passing the previous chunk's summary for continuity, then combine the summaries (repeat if the combination is still too long). Each chunk's session starts empty, so each request has the full window.

## Trap: unbounded history in a single-turn feature

```swift
// ❌ Every entry ever logged goes into the prompt: works in testing, fails for heavy users
let prompt = "Summarize these entries:\n" + allEntries.map(\.text).joined(separator: "\n")
```

```swift
// ✅ Cap the data by an explicit budget, most recent first
let recent = allEntries.sorted { $0.date > $1.date }.prefix(20)
let prompt = "Summarize these entries:\n" + recent.map(\.text).joined(separator: "\n")
```

Test with the largest realistic data set, not the demo data.
