# Guided generation

**SDK Version:** iOS, iPadOS, macOS, visionOS 26.0 and later

`@Generable` turns a Swift type into a schema. The framework uses constrained sampling, so the model can only produce output that decodes into that type. Prefer guided generation over parsing free text whenever the result feeds code.

## Rules

- **`@Generable` on structs and enums (including enums with associated values); `@Guide` only on stored properties.** Nested `@Generable` types are fine.
- **Supported leaf types:** `String`, `Bool`, `Int`, `Float`, `Double`, `Decimal`, arrays of supported types, and other `@Generable` types.
- **Properties are generated in declaration order.** Put context the model needs first and conclusions last. A reasoning field placed before the answer lets the model "think" without the reasoning leaking into the answer.
- **Names are part of the prompt.** The schema, property names included, is sent to the model. `dueDate` guides better than `d2`. Write names and descriptions in a language the model supports.
- **Descriptions short.** Every description costs context tokens and latency. Skip `@Guide` on self-explanatory fields.
- **Fixed set → enum.** If the output must be one of a known list, make it a `@Generable enum`, not a `String` with "one of: …" in the description.
- **No figures you can compute.** Do not ask the model for totals, averages, dates or scores you could calculate. Generate the words, compute the numbers.

## Guide catalog (`GenerationGuide`)

| Guide | Applies to | Effect |
| --- | --- | --- |
| `.anyOf(["a", "b"])` | `String` | Value is one of the strings |
| `.constant("x")` | `String` | Value is exactly the string |
| `.pattern(/regex/)` | `String` | Value matches the regex |
| `.range(1...5)` | numeric | Value within the range |
| `.minimum(_:)`, `.maximum(_:)` | numeric | Lower / upper bound |
| `.count(3)` or `.count(2...4)` | arrays | Exact count or count range |
| `.minimumCount(_:)`, `.maximumCount(_:)` | arrays | Bounds on element count |
| `.element(_:)` | arrays | Applies a guide to each element |

```swift
@Generable
struct WeeklyRecap {
    @Guide(description: "Two to six words, no final period")
    var title: String

    @Guide(description: "One short sentence per fact", .count(2...3))
    var highlights: [String]

    var mood: Mood

    @Generable
    enum Mood {
        case encouraging
        case neutral
        case cautious
    }
}
```

## Trap: asking the model to invent numbers

```swift
// ❌ The model computes or invents the percentage
@Generable
struct Recap {
    @Guide(description: "Summary including the percentage change since last week")
    var summary: String
}
```

```swift
// ✅ Swift computes, the model only words it
guard previous > 0 else { return firstWeekRecap() }            // no comparison possible: avoid dividing by zero
let change = Int(((current - previous) / previous * 100).rounded())   // current, previous: Double
let prompt = "Weekly change: \(change)%. Write one encouraging sentence about it. Do not mention any other number."
let recap = try await session.respond(to: prompt, generating: WeeklyLine.self).content

@Generable
struct WeeklyLine {
    @Guide(description: "One encouraging sentence, no numbers other than the given change")
    var sentence: String
}
```

Small models produce plausible but wrong arithmetic. Anything shown to the person as a fact must come from code.

## Trap: long examples in descriptions

```swift
// ❌ A full example in the description: costs tokens and gets copied verbatim
@Guide(description: "A title like 'A calm week with steady progress on all your goals and habits'")
var title: String
```

```swift
// ✅ Constraint, not example
@Guide(description: "Two to six words")
var title: String
```

## includeSchemaInPrompt

`respond(to:generating:includeSchemaInPrompt:options:)` sends the schema description into the prompt (default `true`), which biases the model toward the expected structure. Set it to `false` only for repeated requests of the same type in one multi-turn session, where the model already saw the schema, to save tokens.

## DynamicGenerationSchema

When the structure is only known at runtime (user-defined fields, server-driven forms), build a `DynamicGenerationSchema`, wrap it in `GenerationSchema(root:dependencies:)` (this initializer throws on duplicate or conflicting names and undefined references), call `respond(to:schema:)`, and read values from the returned `GeneratedContent` with `value(_:forProperty:)`. Prefer a static `@Generable` type whenever the structure is known at compile time.
