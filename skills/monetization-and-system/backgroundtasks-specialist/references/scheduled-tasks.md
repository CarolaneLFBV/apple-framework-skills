# Scheduled tasks: app refresh and processing

**SDK Version:** `BGAppRefreshTask`, `BGProcessingTask`, `BGTaskScheduler`, `submit(_:)`: iOS 13 (`submit(_:)` deprecated in iOS, iPadOS, Mac Catalyst, tvOS and visionOS 27). `submitTaskRequest(_:)` (async) and `submitTaskRequest(_:completionHandler:)`: 27. SwiftUI `backgroundTask(_:action:)` with `.appRefresh`: iOS 16, watchOS 9; with `.processingTask(_:)`: iOS, iPadOS, Mac Catalyst, tvOS, watchOS 27.

## Setup

1. **Signing & Capabilities › Background Modes**: "Background fetch" for app refresh, "Background processing" for processing tasks.
2. **Info.plist**: list every task identifier in `BGTaskSchedulerPermittedIdentifiers` (reverse-DNS strings, for example `com.example.app.refresh`). Submitting an identifier that isn't listed fails with `notPermitted`. Adding this key disables the legacy `application(_:performFetchWithCompletionHandler:)` and `setMinimumBackgroundFetchInterval(_:)`.
3. **Register every identifier before the app finishes launching** (in `application(_:didFinishLaunchingWithOptions:)`), and **register before any submit**: submitting an identifier with no registered handler raises an exception. The system can launch the app in the background to run a task; a missing handler then crashes the app. Registering the same identifier twice also kills the app. Only the main app registers; extensions can submit.
4. **Limits**: at most **1 refresh request** and **10 processing requests** pending at once. Use one refresh identifier per app; more fail with `tooManyPendingTaskRequests`.

## Isolation (Swift 6)

`register(forTaskWithIdentifier:using:launchHandler:)` takes a non-`@Sendable` closure that the system calls on its own queue when `using` is `nil`. In a project with **Default Actor Isolation = MainActor** (the Xcode 26+ app template), a type without an annotation is `@MainActor`, its closures are inferred `@MainActor`, and the runtime isolation check **crashes the app on every background launch**. Either declare the registering type `nonisolated` (as below), or pass `using: .main` and keep the handler main-actor code. Never pass `using: nil` from a main-actor context.

## UIKit / app delegate

```swift
import BackgroundTasks
import os

nonisolated enum BackgroundRefresh {
    static let identifier = "com.example.app.refresh"

    /// Call from application(_:didFinishLaunchingWithOptions:), before schedule().
    static func register() {
        let registered = BGTaskScheduler.shared.register(forTaskWithIdentifier: identifier, using: nil) { task in
            handle(task as! BGAppRefreshTask)
        }
        assert(registered, "Add \(identifier) to BGTaskSchedulerPermittedIdentifiers")
    }

    static func schedule() async {
        let request = BGAppRefreshTaskRequest(identifier: identifier)
        request.earliestBeginDate = Date(timeIntervalSinceNow: 15 * 60)   // a minimum, not a schedule
        do {
            if #available(iOS 27, tvOS 27, visionOS 27, *) {
                try await BGTaskScheduler.shared.submitTaskRequest(request)
            } else {
                try BGTaskScheduler.shared.submit(request)
            }
        } catch {
            // notPermitted, tooManyPendingTaskRequests, unavailable (see testing-and-debugging.md)
        }
    }

    private static func handle(_ task: BGAppRefreshTask) {
        // BGTask isn't annotated Sendable; it's safe to complete from another thread.
        nonisolated(unsafe) let task = task
        let completed = OSAllocatedUnfairLock(initialState: false)
        let complete: @Sendable (Bool) -> Void = { success in
            let first = completed.withLock { done in defer { done = true }; return !done }
            if first { task.setTaskCompleted(success: success) }      // exactly once
        }

        Task { await schedule() }                           // chain the next refresh; don't await it before the work
        let work = Task {
            do {
                try await FeedStore.shared.refresh()       // your code; should throw CancellationError when cancelled
                complete(!Task.isCancelled)
            } catch {
                complete(false)
            }
        }
        task.expirationHandler = {
            work.cancel()
            complete(false)                                 // even if the work doesn't stop promptly
        }
    }
}
```

`FeedStore` stands for your code. Schedule the first request when the app goes to the background (`sceneDidEnterBackground` or `scenePhase == .background`). The once-guard lets the expiration handler complete the task even if the work doesn't stop in time; if `refresh()` swallows cancellation and returns normally, the `Task.isCancelled` check still reports failure.

## SwiftUI

```swift
@main
struct MyApp: App {
    @Environment(\.scenePhase) private var scenePhase     // two-parameter onChange: iOS 17

    var body: some Scene {
        WindowGroup { ContentView() }
            .onChange(of: scenePhase) { _, phase in
                if phase == .background { Task { await BackgroundRefresh.schedule() } }
            }
            // With the modifier, don't call BackgroundRefresh.register() (double registration kills the app).
            .backgroundTask(.appRefresh(BackgroundRefresh.identifier)) {
                Task { await BackgroundRefresh.schedule() }      // don't await it before the work
                await FeedStore.shared.refreshIgnoringErrors()
            }
    }
}
```

- The modifier registers the handler for you; the identifier still goes in `BGTaskSchedulerPermittedIdentifiers`, and you still submit requests yourself. On 27, `.processingTask(_:)` does the same for processing tasks.
- When the closure returns, the task completes; when the time runs out, the closure's task is **cancelled**: check `Task.isCancelled` or use cancellation-aware APIs.
- Don't also register the same identifier with `BGTaskScheduler` (double registration kills the app).
- Apple DTS has reported crashes on background launch where SwiftUI registered the handler too late ("All launch handlers must be registered before application finishes launching", iOS 18.4). If you see that crash, register in `application(_:didFinishLaunchingWithOptions:)` through a `UIApplicationDelegateAdaptor` instead of using the modifier.

## Processing tasks

```swift
let request = BGProcessingTaskRequest(identifier: "com.example.app.cleanup")
request.requiresExternalPower = true          // usually: run while charging
request.requiresNetworkConnectivity = false
request.earliestBeginDate = Date(timeIntervalSinceNow: 60 * 60)
if #available(iOS 27, tvOS 27, visionOS 27, *) {
    try await BGTaskScheduler.shared.submitTaskRequest(request)
} else {
    try BGTaskScheduler.shared.submit(request)
}
```

Processing tasks can run for minutes, typically at night while charging. Make the work resumable: save progress in steps, so an expiration doesn't lose everything.

## Rules

- **Always call `setTaskCompleted(success:)`** exactly once, including after expiration. A task that never completes counts against the app, and the system schedules it less often.
- **Resubmitting the same identifier replaces** the pending request. Reschedule inside the handler to keep a refresh chain going.
- **`earliestBeginDate` is a minimum.** The real time depends on the system's prediction of app usage; an app the person rarely opens gets few or no refreshes.
- **Expiration handler**: cancel quickly and don't start new work. It can be called while your work is in progress on another thread: make shared state thread-safe.
- **The app was launched in the background**: no UI. Don't assume scenes or view models exist; use your data layer directly.
- **Don't hold file or SQLite locks in an App Group container when the task ends**: the app is killed on suspension (`0xdead10cc`). Finish transactions before completing the task.
- **On 27, never `await submitTaskRequest` before the work** or on a path that must finish quickly: the answer can take an arbitrary time.
- **Background launches can happen while the device is locked** (after first unlock): files the task reads need `FileProtectionType.completeUntilFirstUserAuthentication` (or weaker) and keychain items `kSecAttrAccessibleAfterFirstUnlock`; otherwise check `UIApplication.shared.isProtectedDataAvailable` and complete with `success: false`.
- **Cancel pending requests** with `cancel(taskRequestWithIdentifier:)` or `cancelAllTaskRequests()` when the feature is turned off or the person signs out.
- **Force-quitting the app in the app switcher stops scheduled tasks** until the person opens it again.
