# Image prompts

**SDK Version:** iOS, iPadOS, macOS, visionOS, watchOS 27.0 and later

SDK 27 adds images to prompts. An `Attachment` goes into the prompt builder next to text; the framework scales, converts and orients the image before sending it.

```swift
func labelPhoto(_ image: CGImage) async throws -> PhotoLabel {
    let session = LanguageModelSession()
    return try await session.respond(
        generating: PhotoLabel.self,
        options: GenerationOptions(samplingMode: .greedy)
    ) {
        "Choose the label that best describes this photo."
        Attachment(image)
    }.content
}

@Generable
enum PhotoLabel { case receipt, document, food, landscape, other }
```

## Sources

- `Attachment(_:orientation:)` with a `CGImage` (also `CIImage` and `CVPixelBuffer`, the best fit for camera and video frames).
- `Attachment(imageURL:orientation:)` for a file URL; the image type is inferred from its `UTType`. Check that the URL points to an image.
- Pass `orientation:` when the pixels are not already upright (frames from AVFoundation, for example).
- `.label("name")` names an attachment so the prompt and tools can refer to it.

## Rules

- **Ask for a specific task.** "List the food items in this photo" works far better than "What's in this image?".
- **Crop to the region of interest** before attaching when only part of the image matters.
- **Constrain the output** with a `@Generable` type, and use greedy sampling when the same image must always give the same answer.
- **Start on device.** Move to `PrivateCloudComputeLanguageModel` only when the task needs more reasoning or context.
- **Check safety per input.** Run your own checks on each image and on the combined input, and tell the person how their photos are used.

## Images in tools

A tool argument of type `ImageReference` lets the model point a tool at an image already in the transcript. Resolve it with `resolved(in:)` against the session's transcript; it returns `nil` if the image is not there, so return a short explanatory string in that case.

Apple also provides two ready-made tools, declared in the **Vision** framework (`import Vision`, 27.0+): `OCRTool` (returns the text recognized in an image) and `BarcodeReaderTool` (returns decoded barcodes with their symbology). Add them to a session like any tool; both let you override their default name and description. `BarcodeReaderTool` does not run in Simulator: test it on device.

```swift
import FoundationModels
import Vision

let session = LanguageModelSession(tools: [OCRTool()])
let summary = try await session.respond {
    "Summarize the text on this receipt in one line."
    Attachment(receiptImage).label("receipt")
}.content
```
