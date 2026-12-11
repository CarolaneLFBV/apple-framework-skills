# Changes in the 27 SDKs

**SDK Version:** 27 (platforms per item). Gate each with `#available`.

## Capture

- **Pro Video Storage**: `AVProVideoStorage` (`isSupported`, optional `shared`, `initialCapacity`, `remainingCapacity`, `replenishCapacity(completionHandler:)`, `busyReasons`, `openSettings()`), with `isProVideoStorageSupported` / `usesProVideoStorage` on `AVCaptureMovieFileOutput` and `AVAssetWriter`. iOS, iPadOS, Mac Catalyst, macOS, tvOS 27. Pre-allocated storage for high data rate capture such as ProRes. Use `busyReasons`, not the `isBusy` and non-optional `shared` from WWDC26 slide code. See `video-capture.md`.
- **Focus tracking**: `AVCaptureDevice.isContinuousAutoFocusTrackingEnabled` (check the active format's `isContinuousAutoFocusTrackingSupported` first; set it inside `lockForConfiguration()`; it engages only with `.continuousAutoFocus`; needs a metadata output delivering `.focusTrackedObject`. Unsupported use, or a device configured for Cinematic Video, raises an exception, which Swift can't catch). iOS, iPadOS, Mac Catalyst, macOS, tvOS 27.
- **Lens switching**: `setPrimaryConstituentDeviceSwitchingBehaviorLockedWith(_:)` with `isPrimaryConstituentDeviceSwitchingBehaviorLockedWithDeviceSupported`.
- **Camera launch guidance** (WWDC26): build the preview first and defer the rest. Deferred start itself is iOS 26 (`capture-session.md`); pair it with responsive capture (iOS 17, `photo-capture.md`).

## Export and playback

- **Resumable export**: `AVAssetExportSession.configureForResumableExport() async -> ResumptionState` (iOS, macOS, tvOS, visionOS 27). Call it after configuring the session (preset, file type, `directoryForTemporaryFiles`) and before exporting; `.resumable(isResumingFromPreviousState:)` means a previous partial export continues; `.notResumable(failureReason:)` explains why not. See `assets-and-export.md`.
- **Access log**: `AVPlayerItem.fetchAccessLog(completionHandler:)` / `await item.accessLog` (all platforms 27).

## Audio session (AVFAudio)

- **Non-blocking activation**: `try await AVAudioSession.sharedInstance().activate(options:)` and `deactivate(options:)` (iOS, tvOS, visionOS 27; activation was already on watchOS).
- **Resumption**: `resumptionRecommendationNotification` with a `ResumptionContext` (`resumptionContextKey`), and `InterruptionContext` with the interruption's reason. See `audio-session.md`.

## Platform

- **UIKit apps must use the scene life cycle** when built with the 27 SDK, or they fail to launch (iOS 27 release notes; TN3187). This applies to every UIKit app, camera apps included.
