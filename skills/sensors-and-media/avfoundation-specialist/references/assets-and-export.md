# Assets and export

**SDK Version:** Async property loading (`load(_:)`, `loadTracks(withMediaType:)`): iOS 15 (synchronous properties deprecated in iOS 16). `AVAssetExportSession.export(to:as:isolation:)` and `states(updateInterval:)`: iOS 18. `configureForResumableExport()`: iOS, macOS, tvOS, visionOS 27. `AVVideoComposition.Configuration`: 26, not Mac Catalyst (`AVMutableVideoComposition` deprecated in 26; on Mac Catalyst use `videoComposition(with:applyingCIFiltersWithHandler:)`). `AVAssetImageGenerator.image(at:)` async: iOS 16. `dynamicRangePolicy`: iOS 18.

## Load properties asynchronously

```swift
let asset = AVURLAsset(url: url)
let (duration, tracks) = try await asset.load(.duration, .tracks)
let videoTracks = try await asset.loadTracks(withMediaType: .video)
let size = try await videoTracks.first?.load(.naturalSize)
```

Never read `asset.duration` or `asset.tracks` synchronously: they block until loaded and are deprecated.

## Export (iOS 18)

```swift
func export(_ asset: AVAsset, to url: URL, progress: @escaping @Sendable (Double) -> Void) async throws {
    guard let session = AVAssetExportSession(asset: asset, presetName: AVAssetExportPresetHEVCHighestQuality) else {
        throw ExportError.unsupported
    }
    let states = session.states(updateInterval: 0.2)      // Sendable sequence; the session itself isn't Sendable
    let progressTask = Task {
        for await state in states {
            if case .exporting(let p) = state { progress(p.fractionCompleted) }
        }
    }
    defer { progressTask.cancel() }
    try await session.export(to: url, as: .mov)          // throws on failure; cancellation cancels the export
}

enum ExportError: Error { case unsupported }
```

Before iOS 18, use `exportAsynchronously(completionHandler:)` and check `status` and `error`.

- The output file must not exist; delete it first.
- Check compatibility with `determineCompatibility(ofExportPreset:with:outputFileType:completionHandler:)` (or its async form) before offering a preset.
- **Resumable export (27)**: set `outputURL`, `outputFileType` and `directoryForTemporaryFiles`, then call `await session.configureForResumableExport()` after configuring and before exporting; `.resumable(isResumingFromPreviousState:)` continues a previous partial export, `.notResumable(failureReason:)` still allows a normal export (bind with `case .resumable(let isResuming)` / `case .notResumable(let reason)`; not on Mac Catalyst).
- Long exports that should survive leaving the app: pair with `BGContinuedProcessingTask` (iOS 26; see the backgroundtasks-specialist skill).

## Editing

- Compose with `AVMutableComposition` (insert time ranges of tracks) and `AVMutableAudioMix` for volume.
- Video compositions on 26+: build an `AVVideoComposition.Configuration` (`try await .init(for: asset, prototypeInstruction:)`), then `AVVideoComposition(configuration:)`; for Core Image filters, `try await AVVideoComposition(applyingFiltersTo: asset, applier:)`. On iOS 16–25, `try await AVVideoComposition.videoComposition(with:applyingCIFiltersWithHandler:)`. `AVMutableVideoComposition` and the synchronous `init(asset:applyingCIFiltersWithHandler:)` are deprecated.
- Apply the source track's `preferredTransform` or rotated videos come out sideways.

## Thumbnails

`AVAssetImageGenerator(asset:)` with `appliesPreferredTrackTransform = true`, `maximumSize` set to what the UI needs, and `try await generator.image(at: time).image`. Set `dynamicRangePolicy` (iOS 18) to keep HDR.
