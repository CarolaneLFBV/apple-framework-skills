# Testing and debugging

**SDK Version:** BackgroundTasks: iOS 13.

The delay between submitting a task and the system running it can be many hours. During development, trigger tasks from the debugger. These commands call **private** methods: use them only in the debugger, never in code, or the app is rejected. They work **on devices only**.

## Launch a task

1. Set a breakpoint after a successful submit (`submitTaskRequest` on 27, `submit(_:)` before), run on a device, and wait for it to pause.
2. In the debugger console:

```
e -l objc -- (void)[[BGTaskScheduler sharedScheduler] _simulateLaunchForTaskWithIdentifier:@"com.example.app.refresh"]
```

3. Resume: the system calls the launch handler.

## Force expiration

With a breakpoint inside the running task:

```
e -l objc -- (void)[[BGTaskScheduler sharedScheduler] _simulateExpirationForTaskWithIdentifier:@"com.example.app.refresh"]
```

Resume: the expiration handler runs. Check that the work stops and `setTaskCompleted` is called.

## Submission errors

On 27, `submitTaskRequest` can report these after a delay, through its completion handler or the async throw.

| `BGTaskScheduler.Error.Code` | Meaning |
| --- | --- |
| `notPermitted` | Identifier missing from `BGTaskSchedulerPermittedIdentifiers`, the Background Mode is missing, or an unsupported `requiredResources` (such as `.gpu` without the entitlement or device support) |
| `tooManyPendingTaskRequests` | More than 1 pending refresh request or 10 pending processing requests (reuse identifiers; one refresh identifier per app) |
| `unavailable` | The app or extension can't schedule background work (Background App Refresh turned off, simulator, some extensions) |
| `immediateRunIneligible` | A continued processing request with `.fail` couldn't start right away |

Inspect what's pending with `getPendingTaskRequests(completionHandler:)` (or its async form).

## Common failures

| Symptom | Likely cause |
| --- | --- |
| Crash on background launch | Handler not registered before the end of launch, registered twice, a MainActor-isolated handler called on the scheduler's queue (Swift 6 default isolation), or SwiftUI's modifier registering too late |
| Exception on submit | Submitted before registering the identifier |
| Task never runs | Background App Refresh off for the app or Low Power Mode, app rarely used, force-quit, `earliestBeginDate` far away, testing in the simulator |
| Works while unlocked, fails at night | Files or keychain items protected until unlock (`.complete`, `WhenUnlocked`) |
| Runs once, then stops | Not rescheduled inside the handler |
| Runs less and less often | Tasks not completed (`setTaskCompleted` missing) or frequently expiring |

## Rules

- **Test on a device** with Background App Refresh on, both with and without Low Power Mode.
- **Log** each submit, launch, expiration and completion with `Logger`; read them in Console.
