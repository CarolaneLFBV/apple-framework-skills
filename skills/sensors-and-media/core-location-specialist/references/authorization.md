# Authorization

**SDK Version:** When In Use / Always: iOS 8. Accuracy authorization (`accuracyAuthorization`, `requestTemporaryFullAccuracyAuthorization(withPurposeKey:)`): iOS 14. `CLServiceSession`: iOS 18, watchOS 11, tvOS 18, visionOS 1 (not available on macOS; available on Mac Catalyst 18). Implicit When In Use from the concurrency APIs: iOS 18.

## Info.plist

| Key | When |
| --- | --- |
| `NSLocationWhenInUseUsageDescription` | Required for any location use (iOS, iPadOS, watchOS, visionOS, tvOS) |
| `NSLocationUsageDescription` | macOS |
| `NSLocationAlwaysAndWhenInUseUsageDescription` | The app requests Always |
| `NSLocationTemporaryUsageDescriptionDictionary` | Purpose keys for temporary full accuracy |
| `NSLocationDefaultAccuracyReduced` | `YES` if the app works with approximate location by default |
| `NSLocationRequireExplicitServiceSession` | `YES` to stop the implicit authorization requests (see below) |

Write usage strings that name the feature and the benefit ("Shows cafés near you"), not "This app needs your location".

## Service sessions (iOS 18)

A `CLServiceSession` declares what a workflow needs; Core Location asks when possible and re-asks after temporary authorization lapses.

```swift
import CoreLocation

@MainActor
final class NearbyFeature {
    private var session: CLServiceSession?

    func begin() {        // call while the app is in the foreground
        session = CLServiceSession(authorization: .whenInUse,
                                   fullAccuracyPurposeKey: "NearbySearch")
    }

    func end() {
        session?.invalidate()
        session = nil
    }
}
```

- Requirements: `.none`, `.whenInUse`, `.always`. Hold a strong reference for as long as the workflow runs.
- **Create sessions in the foreground.** After a background relaunch, recreate the session immediately at launch.
- **Implicit session**: when the app iterates `CLLocationUpdate` or `CLMonitor` events, or holds a `CLBackgroundActivitySession`, Core Location behaves as if a When In Use session existed and may prompt. Set `NSLocationRequireExplicitServiceSession` to `YES` to control exactly when prompts appear; then nothing is delivered without an explicit session.
- `session.diagnostics` is an async sequence of `CLServiceSession.Diagnostic` values; use it to explain degraded states (denied, insufficient authorization, reduced accuracy).

## Without sessions (CLLocationManager)

Call `requestWhenInUseAuthorization()` and react in `locationManagerDidChangeAuthorization(_:)`; read `authorizationStatus` and `accuracyAuthorization` on the manager. See `location-manager.md`.

## Always

- Request When In Use first, explain the background benefit in your UI, then request Always (`CLServiceSession(authorization: .always)` or `requestAlwaysAuthorization()`) when the person turns on the feature that needs it.
- **The Always upgrade can be requested only once**: request it at the moment the person turns on the feature; afterwards, send them to Settings.
- **Provisional Always**: if the app calls `requestAlwaysAuthorization()` while the status is not determined and the person picks Allow While Using App, the app reports `.authorizedAlways`. The system later asks, usually when the app isn't running, whether to keep it; if the person declines, the status drops to `.authorizedWhenInUse`. Don't treat `.authorizedAlways` as final, and handle the downgrade.
- **iOS 18+: Always is effective only while the app holds a `CLServiceSession(authorization: .always)`**, created in the foreground and re-created immediately at every launch, including background relaunches. The implicit session is When In Use only. On iOS 17, Always alone is enough.

## Allow Once and platforms

- **Allow Once** reports `.authorizedWhenInUse`, then reverts to `.notDetermined` when the app is no longer in use: don't persist the status, and `requestAlwaysAuthorization()` is ignored after Allow Once.
- **One-time location**: `LocationButton` (SwiftUI, CoreLocationUI; iOS, Mac Catalyst, watchOS) or `CLLocationButton` grants temporary (Allow Once–style) When In Use authorization when tapped, with one confirmation on the first tap.
- **tvOS and visionOS** support When In Use only (on visionOS, a request for Always becomes When In Use).

## Accuracy

- People can turn off Precise Location: `accuracyAuthorization == .reducedAccuracy` gives a location within a few kilometers, updated rarely.
- Request temporary precise location for a specific task with a purpose key (`fullAccuracyPurposeKey` on the session, or `requestTemporaryFullAccuracyAuthorization(withPurposeKey:)`); it lasts until the app goes to the background.
- Design features to degrade: a weather app works with reduced accuracy; turn-by-turn navigation explains why it needs precise.

## Denied and restricted

- Denied: show the feature's value and a button that opens Settings (`UIApplication.openSettingsURLString`).
- Restricted (parental controls, MDM): the person can't change it; don't send them to Settings.
- Location Services off system-wide: `CLLocationUpdate.authorizationDeniedGlobally` or `CLLocationManager.locationServicesEnabled()` (call it off the main thread).
