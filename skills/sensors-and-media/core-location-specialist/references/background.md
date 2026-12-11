# Background location

**SDK Version:** `CLBackgroundActivitySession`: iOS 17, watchOS 10, visionOS 1 (not macOS). `allowsBackgroundLocationUpdates`: iOS 9. Significant-change service: iOS 4. Visits: iOS 8. macOS doesn't suspend apps; visionOS apps get no background updates.

Most features don't need background location. Use it for route tracking, live navigation, time-sensitive alerts, or reacting immediately to entering a region.

## Setup

1. Enable **Background Modes › Location updates** (adds `location` to `UIBackgroundModes`).
2. With When In Use, start a **`CLBackgroundActivitySession`** in the foreground before the app goes to the background: it shows the location indicator and keeps updates flowing. With Always on iOS 18+, hold a `CLServiceSession(authorization: .always)` created in the foreground (and re-created at launch), and tell the person that updates continue in the background.
3. Keep iterating `liveUpdates` (or `CLMonitor` events).

```swift
import CoreLocation

@MainActor
final class RouteRecorder {
    private var background: CLBackgroundActivitySession?
    private var updates: Task<Void, Never>?

    func startRecording() {               // from a user action, in the foreground
        UserDefaults.standard.set(true, forKey: "recording")
        background = CLBackgroundActivitySession()
        startUpdates()
    }

    func resumeAfterLaunchIfNeeded() {    // call from application(_:didFinishLaunchingWithOptions:)
        let status = CLLocationManager().authorizationStatus
        guard UserDefaults.standard.bool(forKey: "recording"),
              status == .authorizedWhenInUse || status == .authorizedAlways else { return }
        background = CLBackgroundActivitySession()
        startUpdates()
    }

    func stopRecording() {
        UserDefaults.standard.set(false, forKey: "recording")
        updates?.cancel(); updates = nil
        background?.invalidate(); background = nil
    }

    private func startUpdates() {
        updates?.cancel()
        updates = Task {
            do {
                for try await update in CLLocationUpdate.liveUpdates(.otherNavigation) {
                    guard let location = update.location,
                          location.horizontalAccuracy >= 0, location.horizontalAccuracy < 50 else { continue }
                    await RouteStore.shared.append(location)   // RouteStore: your actor
                }
            } catch {}
        }
    }
}
```

## Relaunch

The system can terminate the app while updates are active and relaunch it in the background to deliver queued updates. At launch (in `application(_:didFinishLaunchingWithOptions:)`; SwiftUI apps add a `UIApplicationDelegateAdaptor`):

- Restart the `liveUpdates` loops and `CLMonitor` event loops that were active.
- Recreate the `CLBackgroundActivitySession` and any `CLServiceSession` immediately.
- Persist "was active" yourself (as above); don't restart anything unless the app is authorized.

## Lower-power alternatives

- **Significant-change service** (`startMonitoringSignificantLocationChanges()`; relaunch and background delivery need Always): updates around every 500 m and at most about every 5 minutes, relaunches the app; good for coarse "where am I roughly" features.
- **Visits** (`startMonitoringVisits()`; background delivery needs Always): arrivals and departures at places the person stays.
- **Region monitoring**: `CLMonitor` (see `monitoring.md`).

## Rules

- Persist each update as it arrives; the app can be suspended or terminated at any point.
- Don't do heavy work per update in the background; batch it.
- **App Review**: background location must serve a user-visible feature; explain it in the usage string and the review notes, or expect rejection (Guideline 2.5.4).
- Invalidate the background activity session when recording ends; the indicator otherwise stays.
