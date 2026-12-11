# Photo capture

**SDK Version:** `AVCapturePhotoOutput`: iOS 10. `maxPhotoQualityPrioritization` / `photoQualityPrioritization`: iOS 13. `maxPhotoDimensions` and `supportedMaxPhotoDimensions`: iOS 16. Responsive capture (`isResponsiveCaptureEnabled`, `isZeroShutterLagEnabled`, `isFastCapturePrioritizationEnabled`) and deferred photo processing (`isAutoDeferredPhotoDeliveryEnabled`, `AVCaptureDeferredPhotoProxy`): iOS 17. `isShutterSoundSuppressionSupported`: iOS 18.

## Configure once

After `addOutput(_:)` and **before `commitConfiguration()`** ("supported" values depend on the session's inputs and format; 24 and 48 MP need the `.photo` preset):

```swift
/// Runs on the session actor or queue, never the main actor.
nonisolated func configure(_ output: AVCapturePhotoOutput, device: AVCaptureDevice) {
    output.maxPhotoQualityPrioritization = .quality
    if let largest = device.activeFormat.supportedMaxPhotoDimensions.max(by: {
        Int($0.width) * Int($0.height) < Int($1.width) * Int($1.height)
    }) {
        output.maxPhotoDimensions = largest
    }
    output.isResponsiveCaptureEnabled = output.isResponsiveCaptureSupported
    output.isFastCapturePrioritizationEnabled = output.isFastCapturePrioritizationSupported
}
```

## Capture

```swift
let settings = output.availablePhotoCodecTypes.contains(.hevc)
    ? AVCapturePhotoSettings(format: [AVVideoCodecKey: AVVideoCodecType.hevc])
    : AVCapturePhotoSettings()
settings.maxPhotoDimensions = output.maxPhotoDimensions
settings.photoQualityPrioritization = .quality          // 24 MP (fused) needs .quality; 48 MP works with .balanced or .quality
settings.flashMode = output.supportedFlashModes.contains(.auto) ? .auto : .off
output.capturePhoto(with: settings, delegate: captureDelegate)     // keep a strong reference to the delegate
```

- **With responsive capture**, drive the shutter button's enabled state from `AVCapturePhotoOutputReadinessCoordinator` (`captureReadiness`, iOS 17), and expect several captures in flight at once.
- **Dimensions are a request**: with a lower prioritization the shot can come back smaller; the delivered size is in `AVCaptureResolvedPhotoSettings`.
- **New settings object for every shot**: reusing one raises an exception (use `AVCapturePhotoSettings(from:)` to copy). An unsupported codec or flash mode fails validation the same way.
- **Keep the delegate alive** until `photoOutput(_:didFinishCaptureFor:error:)`; store per-capture delegates in a dictionary keyed by `settings.uniqueID`. Mark delegate methods `nonisolated`.
- Set the rotation angle on the photo connection before capturing (`RotationCoordinator.videoRotationAngleForHorizonLevelCapture`).
- Call `setPreparedPhotoSettingsArray(_:completionHandler:)` with your typical settings to pre-allocate resources and avoid a first-shot delay for high resolutions.
- `photoOutput(_:didFinishProcessingPhoto:error:)` gives an `AVCapturePhoto`; use `fileDataRepresentation()` to save.

## Deferred processing

`isAutoDeferredPhotoDeliveryEnabled` lets the system deliver an `AVCaptureDeferredPhotoProxy` and finish processing later. Enable it **only** when `output.isAutoDeferredPhotoDeliverySupported` (set it before `commitConfiguration()`; setting it when unsupported raises an exception), and only if the app saves straight to Photos and implements `photoOutput(_:didFinishCapturingDeferredPhotoProxy:error:)` (save the proxy with `PHAssetCreationRequest` and the `.photoProxy` resource type). Apps that need the pixels right away (upload, edit, ML) leave it `false`.

## Saving to Photos

Request add-only access (`PHPhotoLibrary.requestAuthorization(for: .addOnly)`, `NSPhotoLibraryAddUsageDescription`) and create the asset with `PHAssetCreationRequest`. Don't ask for full library access to save a photo.

## Rules

- Suppress the shutter sound only where `isShutterSoundSuppressionSupported` is true; elsewhere, the system plays it.
- RAW and ProRAW (`availableRawPhotoPixelFormatTypes`, `isAppleProRAWEnabled`) need their own settings and much more memory; offer them only to people who ask for them.
