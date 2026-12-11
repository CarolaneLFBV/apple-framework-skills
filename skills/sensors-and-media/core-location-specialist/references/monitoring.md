# Monitoring conditions (geofences and beacons)

**SDK Version:** `CLMonitor`: iOS 17, macOS 14, Mac Catalyst 17. Not available to iPhone and iPad apps running on visionOS. Replaces `CLLocationManager` region monitoring (`startMonitoring(for:)`, deprecated).

`CLMonitor` is an actor. Conditions persist across launches under the monitor's name.

```swift
import CoreLocation

/// A long-lived service (one per app): the events task captures the actor strongly.
actor GeofenceService {
    private var monitor: CLMonitor?
    private var eventsTask: Task<Void, Never>?

    func start() async {                    // at every launch, including background relaunches
        guard monitor == nil else { return }
        let monitor = await CLMonitor("geofences")
        self.monitor = monitor
        eventsTask = Task {
            do {
                for try await event in await monitor.events {
                    switch event.state {
                    case .satisfied:   await handleEntry(event.identifier)
                    case .unsatisfied: await handleExit(event.identifier)
                    default: break     // .unknown, .unmonitored
                    }
                }
            } catch {}
        }
    }

    func watch(_ id: String, center: CLLocationCoordinate2D, radius: CLLocationDistance) async {
        let condition = CLMonitor.CircularGeographicCondition(center: center, radius: radius)
        await monitor?.add(condition, identifier: id, assuming: .unsatisfied)
    }

    func unwatch(_ id: String) async { await monitor?.remove(id) }

    func stop() {
        eventsTask?.cancel()
        eventsTask = nil
        monitor = nil          // so start() can run again; conditions persist under the name
    }

    private func handleEntry(_ id: String) async { /* post a notification, log */ }
    private func handleExit(_ id: String) async {}
}
```

## Rules

- **One monitor instance per name** at a time; create it once and keep it.
- **Start iterating `events` at every launch**, including background relaunches: that's how the app receives the event that woke it. Recreate the monitor (and the `.always` service session) in `application(_:didFinishLaunchingWithOptions:)`.
- **Limit: 20 conditions per app** (iOS 18: watch `event.conditionLimitExceeded`). For more places, monitor the nearest ones and re-pick them when the person moves (significant changes).
- **Use realistic radii** (at least ~100 m; GPS and Wi-Fi accuracy make smaller radii unreliable). Entry and exit are detected with a delay; don't promise instant triggers.
- `assuming:` sets the initial state so the first event is meaningful; read `monitor.record(for:)` for the last known event.
- **Geofences that fire while the app isn't running** need Always and, on iOS 18+, a `CLServiceSession(authorization: .always)` created in the foreground and re-created immediately at every launch (on iOS 17, Always alone is enough). A `CLBackgroundActivitySession` fits only a visible, user-started activity (a recorded workout); don't hold one just to monitor conditions. Without these, events wait until the app runs.
- **Beacons**: `CLMonitor.BeaconIdentityCondition(uuid:major:minor:)` for presence; use `CLLocationManager` ranging (`startRangingBeacons(satisfying:)`) for distance, only in the foreground.
- Check `event.accuracyLimited`, `authorizationDenied` and similar diagnostics (iOS 18) when events stop.
