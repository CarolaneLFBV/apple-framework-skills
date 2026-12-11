# Playback

**SDK Version:** `AVPlayer`: iOS 4. SwiftUI `VideoPlayer` (AVKit): iOS 14. `AVPlayerViewController`: iOS 8. `AVPlayerLooper`: iOS 10. Picture in Picture: iOS 9 (iPad), iOS 14 (iPhone). `audiovisualBackgroundPlaybackPolicy`: iOS 15. `AVPlayer.isObservationEnabled` (Swift Observation): all platforms 26.

`AVPlayer`, `AVPlayerItem` and `AVPlayerViewController` are **main-actor** types: create and use them on the main actor.

```swift
import AVKit
import SwiftUI

struct ClipView: View {
    let url: URL
    @State private var player: AVPlayer?

    var body: some View {
        VideoPlayer(player: player)
            .task {
                if player == nil { player = AVPlayer(url: url) }   // create once, not on every appearance
                player?.play()
            }
            .onDisappear { player?.pause() }
    }
}
```

- `VideoPlayer` gives system controls; `AVPlayerViewController` adds Picture in Picture, AirPlay, chapters, subtitles and the full-screen experience. Prefer the system UI over custom controls.
- **Configure the audio session** (`.playback`) before playing, or video sound is muted by the Ring/Silent switch (see `audio-session.md`).

## Observing state

- **Swift Observation (26)**: set `AVPlayer.isObservationEnabled = true` once at launch, **before creating any** `AVPlayer`, `AVQueuePlayer`, `AVPlayerItem` or `AVPlayerItemTrack` (setting it later raises an exception, which Swift can't catch). Then read `player.timeControlStatus` and `item.status` directly in SwiftUI.
- Otherwise use KVO (`publisher(for: \.status)`).
- `AVPlayerItem.status`: play is safe at `.readyToPlay`; at `.failed`, read `item.error`.
- `timeControlStatus` `.waitingToPlayAtSpecifiedRate` means buffering; `reasonForWaitingToPlay` says why. Observe `failedToPlayToEndTimeNotification` and `didPlayToEndTimeNotification`.

## Time

- `addPeriodicTimeObserver(forInterval:queue:using:)` with `queue: .main`; the closure is `@Sendable`, so update UI state inside `MainActor.assumeIsolated { … }`. Keep the token and remove it with `removeTimeObserver(_:)` before the player goes away.
- Seek with `seek(to:toleranceBefore:toleranceAfter:)`: zero tolerance is exact but slower; use it for the end of a scrub, not every drag event.
- Use `CMTime` with a timescale like 600, not `Double` seconds, for frame-accurate work.

## Looping and queues

- Gapless loops: `AVQueuePlayer` + `AVPlayerLooper(player:templateItem:)`; keep the looper alive.
- Playlists: `AVQueuePlayer`.

## Background and Picture in Picture

- Background audio needs the **Audio, AirPlay, and Picture in Picture** background mode and the `.playback` category.
- Video that keeps playing audio in the background: set `player.audiovisualBackgroundPlaybackPolicy = .continuesIfPossible`, or adopt Picture in Picture.
- Publish Now Playing information (`MPNowPlayingInfoCenter`) and handle remote commands (`MPRemoteCommandCenter`) for Lock Screen and Control Center controls.

## Rules

- One `AVPlayer` per visible video; reuse it with `replaceCurrentItem(with:)` instead of creating players per cell in a scrolling list.
- Streaming: use HLS (`.m3u8`); `AVPlayer` handles adaptive bitrate. Don't download whole files to play them.
