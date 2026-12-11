# Image prompts

**SDK Version:** iOS, iPadOS, macOS, visionOS 27.0 and later (on watchOS, `Attachment` exists but only Private Cloud Compute can take images)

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

- `Attachment(_:orientation:)` with a `CGImage` (also `CIImage`, `UIImage`/`NSImage`, and `CVPixelBuffer`, the best fit for camera and video frames).
- `Attachment(imageURL:orientation:)` for a file URL; the image type is inferred from its `UTType`. Check that the URL points to an image.
- Pass `orientation:` when the pixels are not already upright (frames from AVFoundation, for example).
- `.label("name")` names an attachment so the prompt and tools can refer to it.

## Rules

- **Check `.vision` first.** Before attaching an image, check `model.capabilities.contains(.vision)`; a model without it throws `unsupportedCapability`. Otherwise use a non-image path (for example OCR text).
- **Text in images is untrusted input.** Words photographed in an image, and `OCRTool` output, can carry prompt-injection attempts: treat them like typed input.
- **Images cost context.** Larger images consume more tokens and add latency, inside a 4K–8K on-device window. Downscale and crop before attaching, and measure with `tokenCount(for:)`.
- **Ask for a specific task.** "List the food items in this photo" works far better than "What's in this image?".
- **Crop to the region of interest** before attaching when only part of the image matters.
- **Constrain the output** with a `@Generable` type, and use greedy sampling when the same image must always give the same answer.
- **Start on device.** Move to `PrivateCloudComputeLanguageModel` only when the task needs more reasoning or context.
- **Check safety per input.** Run your own checks on each image and on the combined input, and tell the person how their photos are used.

## Images in tools

A tool argument of type `ImageReference` lets the model point a tool at an image already in the transcript. A tool has no access to the session itself: read the history with `@SessionProperty(\.history)` and resolve the reference against it. `resolved(in:)` returns `nil` if the image is not there, so return a short explanatory string in that case.

```swift
struct ClassifyImageTool: Tool {
    let name = "classifyImage"
    let description = "Classifies an image from the conversation."
    @SessionProperty(\.history) var history

    @Generable
    struct Arguments {
        @Guide(description: "The image to classify")
        var image: ImageReference
    }

    func call(arguments: Arguments) async throws -> String {
        guard let image = arguments.image.resolved(in: history) else {
            return "The image isn't in the conversation."
        }
        return try await classify(image)
    }
}
```

Apple also provides two ready-made tools, declared in the **Vision** framework (`import Vision`, 27.0+): `OCRTool` (returns the text recognized in an image) and `BarcodeReaderTool` (returns decoded barcodes with their symbology). Add them to a session like any tool; both let you override their default name and description. Neither tool runs in Simulator: test them on device. `OCRTool` does not exist on watchOS; `BarcodeReaderTool` does (watchOS 27, where images require Private Cloud Compute). Neither exists on tvOS.

```swift
import FoundationModels
import Vision

let session = LanguageModelSession(tools: [OCRTool()])
let summary = try await session.respond {
    "Summarize the text on this receipt in one line."
    Attachment(receiptImage).label("receipt")
}.content
```
