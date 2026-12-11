# Changes in the 27 SDKs

**SDK Version:** iOS, iPadOS, Mac Catalyst, tvOS, visionOS 27 (SwiftUI `processingTask`: also watchOS 27).

| Change | What to do |
| --- | --- |
| `BGTaskScheduler.submit(_:)` is **deprecated** | Use `submitTaskRequest(_:)` (async throws) or `submitTaskRequest(_:completionHandler:)` behind `#available(iOS 27, *)`, keeping `submit(_:)` for older systems |
| `submitTaskRequest` reports errors **asynchronously** | The async form suspends until the scheduler answers, which can take an arbitrary time: if it returns, the request was accepted; errors (`notPermitted`, `tooManyPendingTaskRequests`, `unavailable`, `immediateRunIneligible`) arrive as the throw. Don't await it on a latency-sensitive path (launch, inside a task's handler, right before suspension). The completion-handler form calls back on an arbitrary queue: hop to the main actor before touching UI state |
| SwiftUI `BackgroundTask.processingTask(_:)` | `.backgroundTask(.processingTask("com.example.app.cleanup")) { … }` handles processing tasks the way `.appRefresh` handles refresh |

Apple deprecated `submit(_:)` because some submission errors couldn't be reported reliably through a direct throw (Apple DTS, Developer Forums).

The method's documentation says not to call it from the main thread; Apple DTS has said that note is wrong and the API supports any thread. The async form from a main-actor context is fine.

```swift
import BackgroundTasks
import os

let logger = Logger(subsystem: "com.example.app", category: "background")

func schedule(_ request: BGTaskRequest) async {
    do {
        if #available(iOS 27, tvOS 27, visionOS 27, *) {
            try await BGTaskScheduler.shared.submitTaskRequest(request)
        } else {
            try BGTaskScheduler.shared.submit(request)
        }
    } catch let error as BGTaskScheduler.Error {
        logger.error("Submit failed: \(error.code.rawValue)")    // see testing-and-debugging.md
    } catch {
        logger.error("Submit failed: \(error)")
    }
}
```
