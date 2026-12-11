# Audio session

**SDK Version:** `AVAudioSession`: iOS 3 (not macOS). `AVAudioApplication` (record permission, input mute): iOS 17. Asynchronous `activate(options:)`: watchOS 5; iOS, iPadOS, Mac Catalyst, tvOS, visionOS 27. `deactivate(options:)`, `resumptionRecommendationNotification`, `InterruptionContext`: 27 (watchOS included).

Every app that plays or records audio sets its category; the default (`.soloAmbient`) is silenced by the Ring/Silent switch and stops other audio.

| Need | Category | Common options / mode |
| --- | --- | --- |
| Main purpose is playback (music, podcasts, video) | `.playback` | mode `.moviePlayback` or `.spokenAudio` |
| Sound effects that respect the silent switch and mix | `.ambient` | — |
| Recording | `.record` | — |
| Recording and playback (voice notes, calls) | `.playAndRecord` | `.defaultToSpeaker`, `.allowBluetoothHFP`, mode `.voiceChat` / `.videoChat` |
| Spoken content over other audio | `.playback` | `.duckOthers` or `.interruptSpokenAudioAndMixWithOthers` |

```swift
func activatePlayback() async throws {
    let session = AVAudioSession.sharedInstance()
    try session.setCategory(.playback, mode: .spokenAudio)
    if #available(iOS 27, tvOS 27, visionOS 27, *) {
        guard try await session.activate(options: []) else {     // doesn't block; returns false if not activated
            throw AudioError.activationFailed
        }
    } else {
        // Blocking call: run it off the main thread (this briefly occupies one pool thread on pre-27 systems).
        try await Task.detached { try session.setActive(true) }.value
    }
}

enum AudioError: Error { case activationFailed }
```

## Rules

- **Set the category before activating**, and activate just before playing, not at launch.
- **Deactivate** when your audio stops (`try await session.deactivate(options: .notifyOthersOnDeactivation)` on 27, which returns `Bool`; `setActive(false, options: .notifyOthersOnDeactivation)` before), so other apps can resume.
- **Interruptions**: observe `AVAudioSession.interruptionNotification`. On `.began`, update UI (playback has stopped). On `.ended`, resume only if the options contain `.shouldResume`. On 27, also observe `resumptionRecommendationNotification` (its `ResumptionContext` says whether resuming is recommended).
- **Route changes**: observe `routeChangeNotification`; on `.oldDeviceUnavailable` (headphones unplugged), pause playback.
- **Media services reset**: on `mediaServicesWereResetNotification`, recreate players, engines and the session configuration.
- **Recording permission**: `AVAudioApplication.requestRecordPermission()` (iOS 17) with `NSMicrophoneUsageDescription`.
- **Background audio** needs the Audio background mode and an active `.playback` or `.playAndRecord` session; App Review rejects the mode for apps that don't play audible content.
- Activation can fail (another app holds the hardware, such as during a call): handle the error.
