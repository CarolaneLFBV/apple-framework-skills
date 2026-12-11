# Camera frames and video

**SDK Version:** `VideoProcessor`: iOS 18, macOS 15, tvOS 18, visionOS 2 (watchOS 27). Tracking requests (`TrackObjectRequest`, `TrackRectangleRequest`, `TrackOpticalFlowRequest`): iOS 18 (original `VNSequenceRequestHandler`: iOS 11).

## Live camera frames

Frames arrive in `captureOutput(_:didOutput:from:)` on the video data output's queue (see the avfoundation-specialist skill).

```swift
import AVFoundation
import os
import Vision

nonisolated final class FrameAnalyzer: NSObject, AVCaptureVideoDataOutputSampleBufferDelegate, @unchecked Sendable {
    private let busy = OSAllocatedUnfairLock(initialState: false)
    private let onText: @Sendable ([String]) -> Void

    init(onText: @escaping @Sendable ([String]) -> Void) { self.onText = onText }

    func captureOutput(_ output: AVCaptureOutput, didOutput sampleBuffer: CMSampleBuffer,
                       from connection: AVCaptureConnection) {
        guard busy.withLock({ b in defer { b = true }; return !b }) else { return }   // drop while busy
        guard let pixelBuffer = sampleBuffer.imageBuffer else { busy.withLock { $0 = false }; return }
        nonisolated(unsafe) let buffer = pixelBuffer
        Task {
            defer { busy.withLock { $0 = false } }
            var request = RecognizeTextRequest()
            request.recognitionLevel = .fast
            let lines = (try? await request.perform(on: buffer, orientation: .right)) ?? []
            onText(lines.map(\.transcript))
        }
    }
}
```

- **Drop frames while busy** (as above) or analyze every Nth frame; never queue work per frame.
- Use `.fast` levels and the lowest useful resolution for live analysis.
- Pass the right orientation (`.right` for a portrait back camera when the connection isn't rotated).
- Holding a pixel buffer too long starves the capture pool; finish quickly.

## Tracking

Detect once, then track: use `TrackObjectRequest(detectedObject:)` / `TrackRectangleRequest` on following frames; it's much cheaper than detecting every frame. Re-detect when tracking confidence drops.

**Stateful requests** (`TrackObjectRequest`, `TrackRectangleRequest`, `GeneratePersonSegmentationRequest`, `DetectHumanBodyPose3DRequest`) are classes conforming to `StatefulRequest` (initializers take `frameAnalysisSpacing:`). Create one per tracked subject and perform **that same instance** on each frame, from one task at a time; rebuilding it per frame loses the state.

## Video files: VideoProcessor

```swift
let processor = VideoProcessor(videoURL)
let interval = CMTime(seconds: 1, preferredTimescale: 600)
let scores = try await processor.addRequest(CalculateImageAestheticsScoresRequest(),
                                            cadence: .timeInterval(interval))
processor.startAnalysis()
for try await observation in scores {
    print(observation.timeRange?.start as Any, observation.overallScore)
}
```

Add all requests before `startAnalysis(of:)`; they share decoded frames. With several requests, consume each returned stream concurrently (`withThrowingTaskGroup` or `async let`). `VideoProcessor` takes a local file URL. Pick a cadence instead of every frame, and `await processor.cancel()` when the person leaves.
