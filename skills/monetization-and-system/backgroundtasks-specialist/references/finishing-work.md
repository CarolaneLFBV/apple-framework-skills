# Finishing work in the background

**SDK Version:** `UIApplication.beginBackgroundTask(withName:expirationHandler:)`: iOS 7 (not available to app extensions: use `ProcessInfo.performExpiringActivity(withReason:using:)`). Background `URLSessionConfiguration.background(withIdentifier:)`: iOS 8. SwiftUI `backgroundTask(.urlSession(_:))`: iOS 16.

## beginBackgroundTask

Extra time to finish something already in progress when the app moves to the background (saving a document, sending a small request). The system decides how long (often well under a minute); if it can't grant time, it calls the expiration handler right away. Check `UIApplication.shared.backgroundTimeRemaining` only for diagnostics.

```swift
import UIKit

/// Ends the background task exactly once, from the work or from expiration.
@MainActor
final class BackgroundActivity {
    private var id: UIBackgroundTaskIdentifier = .invalid

    init(name: String) {
        id = UIApplication.shared.beginBackgroundTask(withName: name) { [weak self] in
            self?.end()                             // expiration: end now, or the app is terminated
        }
    }

    func end() {
        guard id != .invalid else { return }
        UIApplication.shared.endBackgroundTask(id)
        id = .invalid
    }
}

@MainActor
func saveWhileBackgrounding(_ document: Document) {
    let activity = BackgroundActivity(name: "Save document")
    Task {
        await document.save()                       // your code
        activity.end()
    }
}
```

`Document` stands for your code.

- **Always end every task you begin**, in the expiration handler too. Unended tasks get the app terminated (and show up as watchdog terminations in crash logs).
- Start it **before** the work, not when the app is already in the background.
- Not for long jobs: use `BGProcessingTask` or `BGContinuedProcessingTask`.

## Background URLSession

The system performs uploads and downloads for the app, even after it's suspended or terminated, and relaunches it to deliver the results.

- Async convenience methods (`data(for:)`, `upload(for:from:)`) aren't supported in background sessions. Transfers created while the app is in the background are treated as discretionary.
- Create the session with `URLSessionConfiguration.background(withIdentifier:)` and a **delegate** (completion-handler APIs aren't supported). Use one session per identifier, created once.
- Uploads must come **from a file** (`uploadTask(with:fromFile:)`).
- When the app is relaunched for session events, recreate the session with the same identifier, store the completion handler from `application(_:handleEventsForBackgroundURLSession:completionHandler:)` (or use SwiftUI's `.backgroundTask(.urlSession("id"))`), and call it after `urlSessionDidFinishEvents(forBackgroundURLSession:)`.
- `isDiscretionary = true` lets the system wait for good conditions (Wi-Fi, power) for non-urgent transfers.
- Downloaded files are deleted after `urlSession(_:downloadTask:didFinishDownloadingTo:)` returns: move them synchronously in that method.

## Rules

- **Don't use `beginBackgroundTask` to keep the app alive** for polling or timers: App Review and the system both stop it.
- **Background sessions survive app termination by the system, not by the person**: a force quit cancels pending transfers.
