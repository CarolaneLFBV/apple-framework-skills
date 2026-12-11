# Video capture and frame processing

**SDK Version:** `AVCaptureMovieFileOutput`: iOS 4. Pause and resume recording on iOS: iOS 18. `AVCaptureVideoDataOutput`: iOS 4. `AVAssetWriter`: iOS 4. `AVProVideoStorage`, `usesProVideoStorage` on `AVCaptureMovieFileOutput` and `AVAssetWriter`: iOS, iPadOS, Mac Catalyst, macOS, tvOS 27.

## Recording to a file

```swift
let movieOutput = AVCaptureMovieFileOutput()
// After adding it to the session (with an audio input if you record sound):
let url = FileManager.default.temporaryDirectory
    .appendingPathComponent(UUID().uuidString)
    .appendingPathExtension("mov")
movieOutput.startRecording(to: url, recordingDelegate: recordingDelegate)
// later: movieOutput.stopRecording()
```

- Mark the recording and sample buffer delegates `nonisolated` (callbacks arrive on AVFoundation queues).
- The recording delegate's `fileOutput(_:didFinishRecordingTo:from:error:)` can report an error **and** a usable file (check `AVErrorRecordingSuccessfullyFinishedKey` in the error's `userInfo`).
- Check free space before long recordings and set `maxRecordedDuration` / `maxRecordedFileSize` where it makes sense.
- Move the file out of the temporary directory (or save it to Photos) when recording finishes.
- Adding audio needs microphone authorization and an `AVCaptureDeviceInput` for the microphone; configure the audio session (`configuresApplicationAudioSessionToMixWithOthers` to keep other audio playing, iOS 18).

## Processing frames

```swift
let videoOutput = AVCaptureVideoDataOutput()
videoOutput.alwaysDiscardsLateVideoFrames = true
videoOutput.videoSettings = [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_420YpCbCr8BiPlanarFullRange]
videoOutput.setSampleBufferDelegate(frameProcessor, queue: frameQueue)   // a dedicated serial queue
```

- The delegate's `captureOutput(_:didOutput:from:)` runs on that queue: mark it `nonisolated` in Swift 6, and keep the work shorter than one frame interval or frames are dropped (`captureOutput(_:didDrop:from:)` tells you why).
- **Don't hold sample buffers**: the pool is small; copy what you need and release the buffer, or capture stalls.
- For Vision requests on frames, throttle (every Nth frame) and run them on their own queue.
- Use `AVAssetWriter` (not `AVCaptureMovieFileOutput`) when you write processed frames or need custom encoding.

## Pro Video Storage (27)

For high data rate recording (ProRes, high frame rates), `AVProVideoStorage` gives pre-allocated storage with deterministic write performance:

```swift
guard AVProVideoStorage.isSupported, let storage = AVProVideoStorage.shared,
      movieOutput.isProVideoStorageSupported, storage.busyReasons.isEmpty else { return }
guard storage.remainingCapacity > 0 else { storage.openSettings(); return }
movieOutput.usesProVideoStorage = true
// AVAssetWriter: check isProVideoStorageSupported and set before startWriting(); unsupported use raises an exception
```

- Use `busyReasons` and the optional `shared` (WWDC26 slide code shows `isBusy` and a non-optional `shared`, which aren't the shipped API).
- Check `remainingCapacity` before recording; `replenishCapacity(completionHandler:)` makes a best-effort attempt to restore it, and `openSettings()` shows the Settings page where the person sizes it.
- Fall back to normal recording when it's unsupported or busy.
