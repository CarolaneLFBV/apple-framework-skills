---
name: vision-whats-new-27
description: "What changed in the Vision framework with the iOS 27, iPadOS 27, macOS 27, tvOS 27, visionOS 27 and watchOS 27 SDKs. Consult when an app built with the 27 SDK lets people select objects in photos, needs Vision models downloaded on demand, gives a Foundation Models session the ability to read text or barcodes in images, or runs Vision on Apple Watch. Covers: GenerateIterativeSegmentationRequest (tap, box or scribble selection with include and exclude points), DownloadableAssetsRequest and asset status, OCRTool and BarcodeReaderTool for LanguageModelSession, Vision on watchOS 27 (ImageRequestHandler, VideoProcessor and other types), PixelBufferObservation.pixelBuffer becoming CVReadOnlyPixelBuffer. Use with vision-specialist for general Vision guidance, and foundation-models-specialist for sessions and tools."
---

This guidance covers the Vision changes in the 27 SDKs (as of Xcode 27.2), grounded in Apple's documentation. Do not invent APIs beyond those listed in the references. Gate every new symbol with `#available` when the deployment target is lower than 27.

For general Vision guidance (requests, coordinates, text, faces), load the vision-specialist skill.

# Guardrails

- **Models can be missing**: for requests that conform to `DownloadableAssetsRequest`, check `assetStatus` and download before performing; don't rely on `perform` to fetch the model.
- **The Foundation Models tools aren't available in the Simulator**; test on devices.
- Seed coordinates use Vision's normalized, lower-left-origin system: flip y from UIKit and SwiftUI.

# References

Ordered by value.

- `references/iterative-segmentation.md`: **Anchor.** Use for "select an object" features. Covers seeds, refinement points and limits, quality levels, handler reuse, and the model download.
- `references/foundation-models-tools.md`: Use when a language model session should read text or codes from images. Covers `OCRTool` and `BarcodeReaderTool`.
- `references/platforms.md`: Use for watchOS 27, availability details, and the `CVReadOnlyPixelBuffer` change.
