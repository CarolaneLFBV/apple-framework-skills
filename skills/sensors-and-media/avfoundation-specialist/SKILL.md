---
name: avfoundation-specialist
description: "Best practices for AVFoundation on iOS, iPadOS, macOS, tvOS and visionOS: camera capture, playback, audio sessions and media export. Consult when writing, reviewing or debugging code that imports AVFoundation or AVKit, or when an app shows a camera preview, takes photos, records video, scans frames, plays audio or video, handles interruptions, or exports media. Covers: camera authorization, AVCaptureSession setup on a dedicated queue, devices and formats, rotation with RotationCoordinator, photo capture (quality prioritization, max dimensions, responsive and deferred capture), movie recording, video data output, deferred start (26), system pressure, 27 additions (Pro Video Storage, resumable export, async audio session activation); AVPlayer and VideoPlayer, item status, time observation; AVAudioSession categories, interruptions, route changes; async asset loading and export; Swift 6 concurrency."
---

This guidance is grounded in Apple's AVFoundation documentation and WWDC sessions (as of the Xcode 27.2 SDK) and production experience. Prefer it over recalled patterns, and do not invent APIs that are not documented in the references below. Check the availability noted in each reference against the deployment target.

Review AVFoundation code following these references, and use them when writing new code. Only load a reference when its topic is actually in play.

When asked to review a camera app, start with `capture-session.md`; for a media player, `playback.md` and `audio-session.md`. Track a full review as a TODO list.

Code samples in the references are independent: type and variable names differ between files.

# Guardrails

- **Public API only.**
- **Never block the main thread** with capture session work: configuring, `startRunning()` and `stopRunning()` are blocking calls. Use a dedicated serial queue or actor.
- **Ask for camera and microphone access in context**, with usage strings that name the feature (`NSCameraUsageDescription`, `NSMicrophoneUsageDescription`), and handle denial.
- **Load asset properties asynchronously** (`try await asset.load(.duration)`); the synchronous properties are deprecated and block.
- **Configure the audio session** for any app that plays or records audio; the default category is rarely right.
- **Isolation**: `AVPlayer`, `AVPlayerItem` and `AVPlayerViewController` are main-actor types. Capture types (`AVCaptureSession`, outputs, `AVAssetExportSession`, `AVAssetWriter`) aren't `Sendable`: keep each owned by one actor or queue. With Default Actor Isolation = MainActor, every capture delegate (photo, recording, sample buffer, deferred start, controls) must be `nonisolated`: callbacks arrive on AVFoundation queues and a main-actor conformance traps at runtime. Also mark `nonisolated` any helper function or type that touches capture objects (or make it a member of the session actor). Declare stateful delegates as `nonisolated final class …: NSObject, AVCapturePhotoCaptureDelegate`, protect their state (`Mutex` on iOS 18, `OSAllocatedUnfairLock` before), and hand results back through a continuation or `AsyncStream`.

# References

Ordered by value.

- `references/capture-session.md`: **Anchor** for camera apps. Covers authorization, session isolation, inputs and outputs, presets and formats, preview, rotation, interruptions, deferred start, hardware cost and system pressure.
- `references/photo-capture.md`: Use for taking photos. Covers `AVCapturePhotoOutput` setup, settings per shot, quality prioritization and dimensions, responsive and deferred capture, and saving to Photos.
- `references/video-capture.md`: Use for recording video or processing frames. Covers movie file output, video data output and its delegate, frame dropping, and Pro Video Storage.
- `references/playback.md`: Use for playing audio or video. Covers `AVPlayer`, `VideoPlayer` and `AVPlayerViewController`, item readiness, time observation, looping, and Picture in Picture.
- `references/audio-session.md`: Use for any audio. Covers categories, modes and options, activation, interruptions, route changes, and background audio.
- `references/assets-and-export.md`: Use for loading, editing or exporting media. Covers async property loading, compositions, `AVAssetExportSession` async export, and image generation.
- `references/changes-in-27.md`: Use for 27 SDK projects. Covers Pro Video Storage, focus tracking, resumable export, access logs, and the new audio session activation and resumption APIs.
- `references/testing-and-debugging.md`: Use when the camera, playback or audio misbehaves.
