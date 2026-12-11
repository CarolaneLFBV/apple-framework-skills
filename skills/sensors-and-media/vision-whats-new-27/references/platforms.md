# Platforms and availability

**SDK Version:** watchOS 27 for the Swift API types listed below.

- **watchOS 27** gains the Swift Vision API: `ImageRequestHandler`, `VideoProcessor`, the normalized coordinate types (`NormalizedPoint`, `NormalizedRect`, `NormalizedCircle`), and requests such as `DetectLensSmudgeRequest`, `GenerateObjectnessBasedSaliencyImageRequest` (smart cropping on the watch), `DetectBarcodesRequest`, `CoreMLRequest`, `GeneratePersonSegmentationRequest` and `TrackObjectRequest`. Check each request's availability before using it on watchOS: not every request is available there (`RecognizeTextRequest`, `RecognizeDocumentsRequest`, `DetectHumanHandPoseRequest` and `DetectHumanBodyPose3DRequest` list no watchOS availability).
- `GenerateIterativeSegmentationRequest` and `DownloadableAssetsRequest` are iOS, iPadOS, macOS, tvOS and visionOS 27, not watchOS.
- `OCRTool` isn't on watchOS or tvOS; `BarcodeReaderTool` is on watchOS 27 but not tvOS.

- **`PixelBufferObservation.pixelBuffer`** (a `CVReadOnlyPixelBuffer`) is available only from 27: read it through `withUnsafeBuffer`, or use `cgImage`, which works on older systems too.

Gate with `#available(iOS 27, macOS 27, tvOS 27, visionOS 27, watchOS 27, *)` as appropriate, and check the symbol's page when targeting watchOS.
