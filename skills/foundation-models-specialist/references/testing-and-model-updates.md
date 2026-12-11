# Testing, profiling and model updates

**SDK Version:** iOS, iPadOS, macOS, visionOS 26.0 and later

The model changes with the OS (26.0–26.3, 26.4 and 27.0 each shipped a different on-device model). The same prompt can produce different output after an update, and an app has no way to pin a model version. Tests and prompt versioning are how you keep a feature stable.

## Make generation testable

Unit tests cannot depend on the real model: it may be unavailable on the test machine, and its output is not deterministic. Put generation behind a protocol and inject a fake.

```swift
protocol RecapGenerating: Sendable {
    func recap(for facts: [String]) async throws -> Recap
}

struct ModelRecapGenerator: RecapGenerating {
    func recap(for facts: [String]) async throws -> Recap {
        let session = LanguageModelSession(instructions: "You write short weekly recaps.")
        return try await session.respond(
            to: "Facts:\n" + facts.joined(separator: "\n"),
            generating: Recap.self
        ).content
    }
}

struct FakeRecapGenerator: RecapGenerating {
    var result: Result<Recap, any Error>
    func recap(for facts: [String]) async throws -> Recap { try result.get() }
}
```

Test the code around the model, which is where bugs live:

- each availability state leads to the right UI;
- each error leads to the right fallback, and `CancellationError` leads to nothing;
- the prompt builder respects its size budget with the largest realistic data;
- figures shown to the person come from code, not from the model output.

`@Generable` types get a memberwise initializer, so fakes can return real values.

## Evaluate the prompts themselves

Prompt quality is not a unit test. Keep a fixed set of representative inputs (including edge cases and hostile inputs) and record the outputs. Review them by hand or with an evaluation script whenever the prompt or the OS changes.

## Model updates

1. Follow Apple's Foundation Models updates page for new model versions.
2. Before an OS update ships, record the current outputs for your evaluation set, and keep a test device on the previous OS so you can compare later.
3. Run the same set on the new model and compare.
4. If a prompt needs to change, version it instead of replacing it: one prompt per model version, chosen with `#available`, newest first. On 27, devices also differ by model variant (AFM 3 Core vs Core Advanced) and context size: Apple notes features often work best when tuned to the model present, so select prompts and budgets per `SystemLanguageModel.default.variant` too (`Variant` is a struct: a `switch` over it needs a `default`).
5. The Private Cloud Compute model updates at any time, for everyone, independently of the OS: its prompts cannot be pinned by OS version and need continuous evaluation.

```swift
func recapInstructions() -> String {
    if #available(iOS 27.0, macOS 27.0, visionOS 27.0, *) {
        return String(localized: "recap-v2", table: "Prompts")
    } else if #available(iOS 26.4, macOS 26.4, visionOS 26.4, *) {
        return String(localized: "recap-v1.1", table: "Prompts")
    } else {
        return String(localized: "recap-v1.0", table: "Prompts")
    }
}
```

Storing prompts in a dedicated String Catalog table (or text files with a changelog) keeps them reviewable. Fetching them from a server allows updates and rollbacks without an app release.

## Profiling

- **Instruments:** Product › Profile, then the Foundation Models template. It shows latency, prompts, output, tool calls and token usage.
- **`#Playground`:** iterate on a prompt in the Xcode canvas, which also shows input and response token counts.
- **Latency:** call `prewarm()` when a request is likely, keep instructions and schemas short, and stream text the person reads.

## Feedback to Apple

For wrong or harmful output, attach `session.logFeedbackAttachment(sentiment:issues:desiredOutput:)` (it returns `Data`) to a Feedback Assistant report.
