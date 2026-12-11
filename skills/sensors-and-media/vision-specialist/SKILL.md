---
name: vision-specialist
description: "Best practices for the Vision framework on iOS, iPadOS, macOS, tvOS, visionOS and watchOS 27. Consult when writing, reviewing or debugging code that imports Vision, or when an app recognizes text (OCR), reads barcodes or QR codes, scans documents, detects faces, body or hand poses, lifts subjects, classifies images, scores aesthetics, or analyzes camera frames or videos. Covers: the Swift API (iOS 18: RecognizeTextRequest, DetectBarcodesRequest, ImageRequestHandler, perform(on:), VideoProcessor) vs the original VN* API; observations and normalized coordinates (lower-left origin) and converting them to UIKit and SwiftUI; text and document recognition (RecognizeDocumentsRequest, 26); faces, poses and segmentation; Core ML models; real-time camera frames; performance, revisions and testing. For iOS 27 changes (iterative segmentation, downloadable models, Foundation Models tools, watchOS), also load vision-whats-new-27."
---

This guidance is grounded in Apple's Vision documentation (as of the Xcode 27.2 SDK) and production experience. Prefer it over recalled patterns, and do not invent requests, observations or properties that are not documented in the references below. Check the availability noted in each reference against the deployment target.

Review Vision code following these references, and use them when writing new code. Only load a reference when its topic is actually in play.

When asked to review a whole codebase, start with `requests-and-handlers.md`, then the reference for each analysis the app performs. Track a full review as a TODO list.

Code samples in the references are independent: type and variable names differ between files.

# Guardrails

- **Public API only.**
- **Prefer the Swift API** (iOS 18, macOS 15: `RecognizeTextRequest`, `ImageRequestHandler`, `async` `perform`) for new code; use `VNRecognizeTextRequest` and other `VN*` types only for older deployment targets.
- **Ground every request and observation type**: Swift request types drop the `VN` prefix and differ in names and properties; check each against the references.
- **Vision coordinates are normalized with the origin at the lower left**: always convert before drawing in UIKit or SwiftUI.
- **Run analysis off the main actor**; Vision work is CPU, GPU and Neural Engine heavy.
- **Images are personal data**: analyze on device, and don't upload images or results without consent.

# References

Ordered by value.

- `references/requests-and-handlers.md`: **Anchor.** Use for any Vision code. Covers the request → perform → observations pattern, handlers, multiple requests, orientation, regions of interest, revisions, errors, and the original API.
- `references/coordinates.md`: Use whenever results are drawn or cropped. Covers normalized points and rects, conversion to image and view coordinates, and orientation.
- `references/text-and-documents.md`: Use for OCR, barcodes and documents. Covers text recognition options, languages, barcodes, document structure (26), and when to use VisionKit's scanners instead.
- `references/faces-poses-segmentation.md`: Use for people and subjects. Covers faces, body and hand poses, person and subject masks.
- `references/camera-and-video.md`: Use for live camera frames and video files. Covers frame throttling, sample buffers, tracking requests, and `VideoProcessor`.
- `references/core-ml-and-classification.md`: Use for classification, feature prints, aesthetics and custom Core ML models.
- `references/testing-and-debugging.md`: Use when results are empty, misplaced or slow.
