# SwiftUI interop and concurrency

**SDK Version:** `NSHostingView`, `NSHostingController`, `NSViewRepresentable`: macOS 10.15. `NSHostingMenu`, `NSAnimationContext.animate(_:changes:completion:)` with SwiftUI animations: macOS 15. `sizingOptions`: macOS 13.

## SwiftUI inside AppKit

```swift
let hosting = NSHostingController(rootView: SettingsView(model: model))
// Default .standardBounds already updates the window's content min/max size.
// Add .preferredContentSize for sheets and popovers:
// hosting.sizingOptions = [.standardBounds, .preferredContentSize]
window.contentViewController = hosting
```

- `NSHostingView` for a view inside an AppKit hierarchy, `NSHostingController` as a content or child view controller.
- Share state with `@Observable` models instead of rebuilding `rootView`.
- `NSHostingMenu` (macOS 15) builds `NSMenu`s from SwiftUI menu content.

## AppKit inside SwiftUI

- `NSViewRepresentable` / `NSViewControllerRepresentable`: create in `make…`, update in `update…` (diff before changing), use a `Coordinator` for delegates and targets, and `sizeThatFits` for sizing.

## Concurrency (Swift 6)

- AppKit types and most delegate protocols (`NSTableViewDelegate`, `NSWindowDelegate`…) are `@MainActor`.
- Callbacks from other frameworks (file coordination, network, AVFoundation) arrive on their own queues: mark those methods `nonisolated`, extract `Sendable` values, and hop with `Task { @MainActor in … }`.
- `NSDocument` reading and writing can happen off the main thread (concurrent reading, asynchronous saving): `read(from:ofType:)` and `write(to:ofType:)` are `nonisolated`, `data(ofType:)` and `fileWrapper(ofType:)` are `@MainActor` (see app-windows-documents).
- Cancel stored tasks when windows close (`windowWillClose`), and capture `[weak self]` in long-running tasks.
