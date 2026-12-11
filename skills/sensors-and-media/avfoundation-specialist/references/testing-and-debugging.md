# Testing and debugging

**SDK Version:** all supported versions.

- **The Simulator has no camera**: test capture on devices; abstract the camera behind a protocol and feed stored images or videos in previews and tests.
- **Playback and audio** work in the Simulator, but the Ring/Silent switch, interruptions (calls, Siri, alarms) and route changes need a device.
- Use the **AVCam** sample as a reference implementation for capture.
- Profile capture with Instruments (Time Profiler, System Trace) and watch `captureOutput(_:didDrop:from:)` reasons.

## Common failures

| Symptom | Likely cause |
| --- | --- |
| Crash when opening the camera | Missing `NSCameraUsageDescription` / `NSMicrophoneUsageDescription` |
| UI freezes when the camera opens | `startRunning()` or configuration on the main thread |
| Black preview | Session not running, layer not attached to the session, camera interrupted or denied |
| Photos or videos rotated wrongly | Rotation angle not set on the capture connection, `preferredTransform` ignored in export |
| Exception on capture | Reused `AVCapturePhotoSettings`, unsupported codec or flash mode, deferred start enabled where unsupported |
| Capture delegate never called | Delegate deallocated (not retained) |
| Frames dropped, preview stutters | Slow work in the sample buffer delegate, held sample buffers, system pressure |
| No sound in video | Audio session category left at the default with the silent switch on |
| Audio doesn't resume after a call | Interruption `.ended` not handled |
| Export fails | Output file exists, incompatible preset/file type |
