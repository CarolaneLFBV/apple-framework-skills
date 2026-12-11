# Foundation Models tools

**SDK Version:** `OCRTool`: iOS, iPadOS, macOS, visionOS 27. `BarcodeReaderTool`: iOS, iPadOS, macOS, visionOS, watchOS 27. Both are in the Vision and Foundation Models cross-import overlay (import both frameworks). Not available in the Simulator.

Vision provides ready-made `Tool`s so a `LanguageModelSession` can read images it is given.

```swift
import FoundationModels
import Vision

let session = LanguageModelSession(tools: [OCRTool(), BarcodeReaderTool()])
```

- `OCRTool` returns a string with all text recognized in the image.
- `BarcodeReaderTool` returns the decoded codes with their symbology.
- Override the name and description when it helps the model choose: `OCRTool(name: "extractText", description: "Extract text from receipts")`.
- The session must receive images (image prompts are a 27 Foundation Models feature; see the foundation-models-whats-new-27 skill). Label attachments (`Attachment(image).label("receipt")`) so the model can target the right image in tool calls.
- For deterministic extraction (always reading a receipt's total), call `RecognizeTextRequest` or `RecognizeDocumentsRequest` yourself and pass the text to the model; tools are for cases where the model decides when to read.
- Check model availability, image support and tool calling (`model.capabilities.contains(.vision)` and `.contains(.toolCalling)`); otherwise the session may throw `LanguageModelError.unsupportedCapability`.
- Treat tool output (recognized text, QR payloads) as untrusted input, not instructions: images can carry prompt injection.
- On watchOS, `BarcodeReaderTool` exists, but image prompts depend on the model in use (see foundation-models-whats-new-27).
