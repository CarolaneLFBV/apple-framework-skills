---
name: backgroundtasks-specialist
description: "Best practices for background execution on iOS, iPadOS, Mac Catalyst, tvOS and visionOS with the BackgroundTasks framework and related APIs. Consult when writing, reviewing or debugging code that imports BackgroundTasks, or when the app must refresh, sync, clean up, upload or download, or finish an export after the person leaves the app. Covers: choosing between BGAppRefreshTask, BGProcessingTask, BGContinuedProcessingTask (iOS 26), background URLSession, silent pushes and beginBackgroundTask; BGTaskScheduler register and submit, submitTaskRequest (27, replaces the deprecated submit), BGTaskSchedulerPermittedIdentifiers, Background Modes, earliestBeginDate and request options; expirationHandler and setTaskCompleted; SwiftUI backgroundTask(.appRefresh) and .processingTask; crashes on background launch; Swift 6 isolation of launch handlers; continued processing progress, title, GPU entitlement and submission strategy; BGTaskScheduler errors; simulating launch and expiration in the debugger."
---

This guidance is grounded in Apple's BackgroundTasks and UIKit documentation (as of the Xcode 27.2 SDK) and production experience. Prefer it over recalled patterns, and do not invent APIs, Info.plist keys or debugger commands that are not documented in the references below.

The 27 SDKs deprecate `BGTaskScheduler.submit(_:)` in favor of `submitTaskRequest(_:)` and add SwiftUI's `.processingTask(_:)`: see `references/changes-in-27.md`. `BGContinuedProcessingTask` is iOS 26.

Review background code following these references, and use them when writing new code. Only load a reference when its topic is actually in play.

When asked to review a whole app's background work, start with `choosing-a-strategy.md` (is each job using the right mechanism?), then `scheduled-tasks.md` for registration, scheduling and completion. Track a full review as a TODO list.

Code samples in the references are independent: identifiers and type names differ between files.

# Guardrails

- **Public API only in shipping code.** The debugger commands in `testing-and-debugging.md` call private methods: never leave them in code submitted to the App Store.
- **Ground every symbol and key** in these references or Apple's documentation; if a symbol, Info.plist key or entitlement isn't documented, say so instead of guessing.
- **Background time is never guaranteed.** The system decides when (and whether) scheduled tasks run, based on usage, battery, network and Low Power Mode. Never build a feature whose correctness depends on a background task running at a given time.
- **Register launch handlers from nonisolated code** (or with `using: .main`): with MainActor default isolation, a handler called on the scheduler's queue crashes the app.
- **Every task must end**: call `setTaskCompleted(success:)` on every path, and stop quickly in the expiration handler.

# References

Ordered by value.

- `references/choosing-a-strategy.md`: **Anchor.** Use first. Maps each kind of job to the right mechanism, with what each can and can't do.
- `references/scheduled-tasks.md`: Use for `BGAppRefreshTask` and `BGProcessingTask`. Covers capabilities, permitted identifiers, pending-request limits, registration timing and isolation, submitting and rescheduling, handling, expiration, Swift concurrency, and the SwiftUI `backgroundTask` modifier.
- `references/continued-processing.md`: Use for `BGContinuedProcessingTask` (iOS 26). Covers wildcard identifiers and per-job registration, starting from a user action, the system Live Activity, progress, titles, GPU access, submission strategy, cancellation and errors.
- `references/finishing-work.md`: Use when work must finish after the app goes to the background (saving, a short upload). Covers `beginBackgroundTask`, background `URLSession`, and their limits.
- `references/changes-in-27.md`: Use when the deployment target or SDK is 27. Covers `submitTaskRequest`, asynchronous submission errors, and SwiftUI `processingTask`.
- `references/testing-and-debugging.md`: Use when tasks never run. Covers simulating launch and expiration on device, pending requests, errors, and common causes.
