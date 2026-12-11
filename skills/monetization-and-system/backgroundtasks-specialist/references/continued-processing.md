# Continued processing (iOS 26)

**SDK Version:** `BGContinuedProcessingTask`, `BGContinuedProcessingTaskRequest`, `BGTaskScheduler.supportedResources`: iOS 26, iPadOS 26. `submitTaskRequest(_:)`: 27 (`submit(_:)` deprecated in 27).

A continued processing task **starts in the foreground** from a person's action (tapping Export) and keeps running if they leave the app. The system shows its progress in a Live Activity, where the person can cancel it. Use it for jobs people start and wait for: exporting video or audio, generating thumbnails for an import, processing a batch of photos.

## Setup

1. **Info.plist**: add a wildcard identifier prefixed with the bundle ID to `BGTaskSchedulerPermittedIdentifiers`, for example `com.example.app.export.*` (a static identifier also works). Apple's article lists only the permitted identifier (and the GPU capability for GPU work); if submission fails with `notPermitted`, check Background Modes too.
2. For GPU work, add the **Background GPU Access** capability (`com.apple.developer.background-tasks.continued-processing.gpu`).
3. **Register per job, just before submitting**, with a unique identifier under the wildcard (`com.example.app.export.<UUID>`). Unlike refresh and processing tasks, these handlers don't need to be registered at launch. Never register the wildcard pattern itself, and never register the same identifier twice (the app is killed).

## Sample

The work starts immediately; the task, when the system runs it, adds background time and mirrors the progress in the Live Activity.

```swift
import BackgroundTasks
import os

/// Holds the running task (if any) and forwards progress to it. Thread-safe.
nonisolated final class ExportProgress: Sendable {
    private struct State { var task: BGContinuedProcessingTask?; var percent = 0; var result: Bool? }
    private let state = OSAllocatedUnfairLock(uncheckedState: State())

    func attach(_ task: BGContinuedProcessingTask) {
        let snapshot = state.withLockUnchecked { $0.task = task; return $0 }
        task.progress.totalUnitCount = 100
        task.progress.completedUnitCount = Int64(snapshot.percent)
        if let success = snapshot.result { task.setTaskCompleted(success: success) }   // work already ended
    }

    func report(_ percent: Int) {
        guard let task = state.withLockUnchecked({ $0.percent = percent; return $0.task }) else { return }
        task.progress.completedUnitCount = Int64(percent)
        task.updateTitle(task.title, subtitle: String(localized: "\(percent)% complete"))
    }

    func finish(success: Bool) {
        let task = state.withLockUnchecked { $0.result = success; return $0.task }
        task?.setTaskCompleted(success: success)
    }
}

nonisolated enum ExportJob {
    /// Call from the button action, while the app is in the foreground.
    static func start() async {
        let identifier = "com.example.app.export.\(UUID().uuidString)"
        let progress = ExportProgress()

        let work = Task {
            do {
                try await VideoExporter.shared.export { progress.report($0) }   // your code, cancellation-aware
                progress.finish(success: true)
            } catch {
                progress.finish(success: false)
            }
        }

        let registered = BGTaskScheduler.shared.register(forTaskWithIdentifier: identifier, using: nil) { task in
            guard let task = task as? BGContinuedProcessingTask else { return }
            task.expirationHandler = { work.cancel() }    // the person cancelled, or the system needs resources
            progress.attach(task)
        }
        guard registered else { return }        // identifier not permitted: the export still runs in the foreground

        let request = BGContinuedProcessingTaskRequest(identifier: identifier,
                                                       title: String(localized: "Exporting video"),
                                                       subtitle: String(localized: "Starting…"))
        if BGTaskScheduler.supportedResources.contains(.gpu) {
            request.requiredResources = .gpu
        }
        request.strategy = .queue                  // default; .fail rejects the request if it can't start now
        do {
            if #available(iOS 27, *) {
                try await BGTaskScheduler.shared.submitTaskRequest(request)
            } else {
                try BGTaskScheduler.shared.submit(request)
            }
        } catch {
            // The export keeps running while the app is in the foreground; tell the person it may pause if they leave.
        }
    }
}
```

`VideoExporter.export(progress:)` stands for your code; it calls the closure with a percentage.

## Rules

- **Submit only in response to a person's action**, while the app is in the foreground.
- **Start the work immediately**, don't wait for the launch handler: with `.queue` the handler may run later, and the request can fail. The task adds background time and the Live Activity to work already in progress.
- **Report progress continuously** through `task.progress` (the task conforms to `ProgressReporting`). The system suggests cancelling tasks that look stuck, and terminates low-progress tasks first under pressure.
- **Titles are shown to people**: localize `title` and `subtitle`, and keep them meaningful; update with `updateTitle(_:subtitle:)`.
- **GPU in the background** needs `requiredResources = .gpu`, a device whose `supportedResources` contains `.gpu`, and the entitlement. Requesting an unsupported resource fails with `notPermitted`.
- **Strategy**: `.queue` (default) waits for room; `.fail` fails with `immediateRunIneligible` when it can't start right away. With `submitTaskRequest` on 27, that error can arrive after a delay.
- Don't rely on `earliestBeginDate`: these tasks start as soon as the system can run them.
- **Cancellation**: when the person cancels in the Live Activity, the expiration handler runs: stop, clean up partial output, and complete with `success: false`.
- **Closing the app in the app switcher cancels the task without calling the expiration handler.** Make the job resumable or detectable on next launch (for example a temporary file or a status record).
- Running tasks count toward a system limit of concurrent continued processing tasks.
