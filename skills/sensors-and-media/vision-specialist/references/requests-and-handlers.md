# Requests and handlers

**SDK Version:** Swift API (`VisionRequest`, `ImageProcessingRequest`, `ImageRequestHandler`, `perform(on:orientation:)`): iOS 18, macOS 15, tvOS 18, visionOS 2 (`ImageRequestHandler` also watchOS 27). Original API (`VNImageRequestHandler`, `VN…Request`): iOS 11, macOS 10.13.

## One request

```swift
import Vision

func recognizeText(in url: URL) async throws -> [String] {
    var request = RecognizeTextRequest()
    request.recognitionLevel = .accurate
    let observations = try await request.perform(on: url)
    return observations.compactMap { $0.topCandidates(1).first?.string }
}
```

Requests are value types (structs, a few classes); configure them before performing. `perform(on:orientation:)` accepts a `URL`, `Data`, `CGImage`, `CIImage`, `CVPixelBuffer` or `CMSampleBuffer`.

## Several requests on one image

```swift
let handler = ImageRequestHandler(cgImage, orientation: .up)
let (faces, text) = try await handler.perform(DetectFaceRectanglesRequest(), RecognizeTextRequest())
```

- One handler per image: it caches intermediate representations, so several requests (or repeated refinements) are cheaper than separate `perform(on:)` calls.
- `performAll(_:)` returns an `AsyncSequence<VisionResult, Never>` that yields each request's result as it completes.

## Orientation

Pass the image's orientation (`CGImagePropertyOrientation`); a `UIImage`'s `imageOrientation` must be converted, and camera buffers need the orientation derived from the capture connection's rotation. Wrong orientation is the main cause of missing text and faces.

## Region of interest and revisions

- `ImageProcessingRequest` requests have `regionOfInterest` (a `NormalizedRect`): restrict analysis to the part of the image that matters (a scan frame), for speed and accuracy.
- Requests take an optional revision; omit it to get the SDK's default, or pin one (`supportedRevisions`) when results must stay stable across OS updates.

## Errors

Performing throws `VisionError` cases (for example invalid input, unsupported revision, or a request that isn't supported on the device). Some requests need specific hardware (`DetectLensSmudgeRequest`, iOS 26: A14 or M1 and later); `supportedRevisions` is static and says nothing about the device, so catch the `VisionError` (unsupported request or compute device) and hide the feature.

## Original API

For iOS 17 and earlier, use `VNImageRequestHandler(cgImage:orientation:options:)` with `perform([VNRequest])` (synchronous, call it off the main thread) and read `request.results`. Don't mix the two APIs in one code path; wrap the old one behind the same async function signature.

## Rules

- Keep image work off the main actor: do image preparation and Vision calls in a `@concurrent` (Swift 6.2+) or `nonisolated` async function, or in an actor that isn't the main actor. A plain `Task {}` started from main-actor code stays on the main actor. The async Swift `perform` doesn't block the main actor while awaiting, but image decoding, conversion and the synchronous `VNImageRequestHandler.perform` must never run there.
- Downscale very large images when the task allows (text in a photo rarely needs 48 MP).
- Reuse request values instead of rebuilding complex configurations per frame.
