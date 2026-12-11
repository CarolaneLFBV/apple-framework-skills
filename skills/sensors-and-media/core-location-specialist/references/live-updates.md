# Live updates

**SDK Version:** `CLLocationUpdate.liveUpdates(_:)`, `isStationary`, `location`: iOS 17, macOS 14, watchOS 10, tvOS 17, visionOS 1. Diagnostic properties (`authorizationDenied`, `authorizationDeniedGlobally`, `authorizationRequestInProgress`, `authorizationRestricted`, `insufficientlyInUse`, `locationUnavailable`, `accuracyLimited`, `serviceSessionRequired`, `stationary`): iOS 18.

## Stream

```swift
import CoreLocation

@available(iOS 18, macOS 15, watchOS 11, tvOS 18, visionOS 1, *)   // diagnostic flags
@MainActor @Observable
final class Tracker {
    var location: CLLocation?
    var problem: String?
    @ObservationIgnored private var task: Task<Void, Never>?

    func start() {
        guard task == nil else { return }
        task = Task {
            do {
                for try await update in CLLocationUpdate.liveUpdates(.fitness) {
                    if update.authorizationDenied { problem = "Location access is off."; continue }
                    guard let location = update.location else { continue }
                    // With Precise Location off, fixes are kilometers wide: keep them, the feature degrades.
                    let maxError: CLLocationAccuracy = update.accuracyLimited ? .greatestFiniteMagnitude : 50
                    guard location.horizontalAccuracy >= 0, location.horizontalAccuracy < maxError,
                          abs(location.timestamp.timeIntervalSinceNow) < 10 else { continue }   // skip stale cached fixes
                    self.location = location
                    problem = update.accuracyLimited ? "Precise location is off." : nil
                }
            } catch {
                problem = error.localizedDescription
            }
        }
    }

    func stop() {
        task?.cancel()      // cancelling the task ends the sequence and stops updates
        task = nil
    }
}
```

## Configurations

`.default`, `.automotiveNavigation`, `.otherNavigation` (cycling, scooters, trains, off-road; boats before 27), `.fitness`, `.airborne`, and `.maritime` (27: vessels on water, including at anchor; guard with `#available` and fall back to `.otherNavigation`). Pick the one that matches the activity: it drives filtering and power use, and navigation configurations snap to roads where relevant.

## Rules

- **The location can be `nil`**: the update may carry only diagnostics. Never force-unwrap.
- **Filter stale and inaccurate fixes**: negative `horizontalAccuracy` means invalid; check `timestamp` for the first fixes, which can be cached.
- **Stationary**: use `stationary` on iOS 18+ (`isStationary` on iOS 17). When it's `true` (on the last update before the pause), Core Location pauses delivery to save power and resumes when the device moves. Don't treat silence as an error.
- **Stop when the feature ends**: cancel the task. The task above retains `self`, so the owner must call `stop()` (for example in `.onDisappear` or on `scenePhase` changes); a loop that's never cancelled keeps GPS running.
- **Not for coarse needs**: `liveUpdates` has no accuracy or distance setting; for city-level or one-shot positions use `CLLocationManager` with a coarse `desiredAccuracy` and `requestLocation()`.
- **One loop per need**: don't start a new `liveUpdates` sequence each time a view appears; own it in a model.
- **One-shot location**: take the first suitable update and cancel, or use `CLLocationManager.requestLocation()`. Don't keep a stream running for a single position.
- On iOS 17, the diagnostic properties don't exist: check `location == nil` and the manager's `authorizationStatus`.
