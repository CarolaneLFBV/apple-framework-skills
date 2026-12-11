# Languages and locales

**SDK Version:** iOS, iPadOS, macOS, visionOS 26.0 and later

The model supports a fixed set of languages, which grows with OS updates. By default it answers in the language of its inputs, which is unpredictable when the inputs mix languages (an English schema, a French note).

## Rules

- **Check `supportsLocale(_:)` before calling the model.** It returns `true` for supported locales and close variants (`en-AU`, `en-NZ`). The full list is `supportedLanguages`. A person on an older OS may lack a language a newer OS supports.
- **Add the locale phrase to the instructions, exactly.** For any locale other than U.S. English, start with `The person's locale is <identifier>.` in English, word for word. The model was trained on this exact phrase; paraphrases lose the benefit. Skip it for U.S. English.
- **Then state the output language explicitly.** "You MUST respond in French." The instruction can be written in any supported language.
- **All model-facing text in a supported language.** Instructions, prompts, `@Generable` property names and `@Guide` descriptions are all read by the model.
- **Handle `unsupportedLanguageOrLocale`.** It is thrown when the input text or the requested output language is unsupported. Tell the person, and switch to the non-AI path.

```swift
func localeInstructions(for locale: Locale = .current) -> String {
    if Locale.Language(identifier: "en_US").isEquivalent(to: locale.language) {
        return ""
    }
    return "The person's locale is \(locale.identifier)."
}

func outputLanguageInstruction(for locale: Locale = .current) -> String {
    let code = locale.language.languageCode?.identifier ?? "en"
    let name = Locale(identifier: "en").localizedString(forLanguageCode: code) ?? code
    return "You MUST respond in \(name)."
}

let instructions = [
    localeInstructions(),
    outputLanguageInstruction(),
    "You write short, friendly summaries of the person's notes.",
].filter { !$0.isEmpty }.joined(separator: "\n")
```

## Trap: mixed-language output

When the schema and instructions are in English and the data is in another language, the model may answer in English, or mix both inside one field. The explicit "You MUST respond in …" instruction fixes most cases. If a field still comes back mixed, add the rule again at the end of the prompt.

## Localizing prompts

Do not translate prompts with the app's String Catalog by default: one well-tested English prompt plus the locale phrase and the output-language instruction is easier to maintain than a prompt per language. Translate a prompt only when testing shows the English version fails for a language.
