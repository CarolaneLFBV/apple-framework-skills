# SwiftUI interop and concurrency

**SDK Version:** `UIHostingController`: iOS 13. `UIHostingConfiguration` (SwiftUI in cells): iOS 16. `sizingOptions`: iOS 16. `UIGestureRecognizerRepresentable`: iOS 18. Swift 6 strict concurrency with `@MainActor` UIKit: Xcode 16+.

## SwiftUI inside UIKit

```swift
let hosting = UIHostingController(rootView: ProfileView(model: model))
hosting.sizingOptions = .intrinsicContentSize      // when the host sizes to the SwiftUI content
embed(hosting, in: containerView)                  // embed(_:in:) from view-controllers.md (standard containment)
```

- Cells: `cell.contentConfiguration = UIHostingConfiguration { RowView(item: item) }.margins(.all, 0)`; don't embed `UIHostingController`s in cells.
- Pass data with `@Observable` models instead of rebuilding `rootView` for every change.

## UIKit inside SwiftUI

- `UIViewRepresentable` / `UIViewControllerRepresentable`: create in `make…`, update in `update…` (called often: diff before changing), use a `Coordinator` for delegates and targets.
- `sizeThatFits(_:uiView:context:)` (iOS 16) for proper sizing.
- `UIGestureRecognizerRepresentable` (iOS 18) reuses UIKit gesture recognizers in SwiftUI.

## Concurrency (Swift 6)

- UIKit types and most delegate protocols (`UICollectionViewDelegate`, `UITableViewDataSource`, …) are `@MainActor`: conforming view controllers are fine as-is.
- Callbacks from other frameworks arrive on their own queues (AVFoundation, HealthKit, network delegates): mark those methods `nonisolated` and hop with `Task { @MainActor in … }`, extracting `Sendable` values first (non-Sendable parameters such as sample buffers can't cross). Core Location delivers on the run loop of the thread that created the manager (main if created on main, where `MainActor.assumeIsolated` is valid).
- **Check the target's Default Actor Isolation and Approachable Concurrency settings**: with `nonisolated(nonsending)` by default (Xcode 26+ templates), a `nonisolated async` function runs on the caller's actor. Mark CPU-heavy async functions `@concurrent` (or put them on a dedicated actor) to leave the main actor.
- Load data in `Task { }` from the view controller (inherits the main actor), awaiting work on other actors; cancel stored tasks in `viewDidDisappear(_:)`, and capture `[weak self]` in long-running tasks (a stored task that captures `self` strongly keeps the controller alive). `guard let self` at the top of a long-running `Task { [weak self] in … }` re-retains `self` for the whole task: unwrap per iteration or after each `await`.
- Don't block the main actor with synchronous file, network or database calls.
