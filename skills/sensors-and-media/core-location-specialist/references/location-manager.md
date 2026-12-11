# CLLocationManager

**SDK Version:** iOS 2. `locationManagerDidChangeAuthorization(_:)`: iOS 14. `headingBody`: 27 (`headingOrientation` deprecated in 27). `CLPlacemark`: deprecated in 27. `CLGeocoder`: deprecated in iOS, macOS and the other 26 SDKs; use MapKit's `MKGeocodingRequest` and `MKReverseGeocodingRequest` (26).

Use the manager for targets before iOS 17 and for features without an async API: heading, visits, significant changes, beacon ranging, `requestLocation()`.

## Swift 6 isolation

The delegate is called on the thread whose run loop created the manager. Create the manager on the main actor and keep the delegate there:

```swift
import CoreLocation

@MainActor @Observable
final class LocationModel: NSObject, CLLocationManagerDelegate {
    private let manager = CLLocationManager()
    var status: CLAuthorizationStatus = .notDetermined
    var location: CLLocation?
    var lastError: String?
    private var wantsLocation = false

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyHundredMeters
    }

    func requestOnce() {
        switch manager.authorizationStatus {
        case .denied, .restricted:
            status = manager.authorizationStatus        // show the "turn on location" state
            return
        default: break
        }
        wantsLocation = true
        if manager.authorizationStatus == .notDetermined {
            manager.requestWhenInUseAuthorization()
        } else {
            manager.requestLocation()
        }
    }

    nonisolated func locationManagerDidChangeAuthorization(_ m: CLLocationManager) {
        let status = m.authorizationStatus
        MainActor.assumeIsolated {
            self.status = status
            if self.wantsLocation, status == .authorizedWhenInUse || status == .authorizedAlways {
                self.manager.requestLocation()     // only when asked, not on the launch callback
            }
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        let last = locations.last
        MainActor.assumeIsolated { self.location = last; self.wantsLocation = false }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: any Error) {
        // CLError.locationUnknown is transient; .denied means stop and explain.
        let message = error.localizedDescription
        MainActor.assumeIsolated { self.wantsLocation = false; self.lastError = message }
    }
}
```

`MainActor.assumeIsolated` is valid only because the manager was created on the main thread. Create managers on the main actor: a manager created on a thread without a run loop never calls its delegate.

## Rules

- **Keep a strong reference** to the manager; a local manager is deallocated and never calls back.
- **Accuracy**: choose the lowest `desiredAccuracy` that works (`kCLLocationAccuracyReduced`, `…Kilometer`, `…HundredMeters`, `…NearestTenMeters`, `…Best`, `…BestForNavigation`) and set `distanceFilter`; `activityType` improves pausing.
- **Background**: set `allowsBackgroundLocationUpdates = true` only while a background feature is active (it raises an exception if the Location updates background mode is missing); keep `pausesLocationUpdatesAutomatically` on with an accurate `activityType`; `showsBackgroundLocationIndicator` for Always apps that track visibly.
- **`requestLocation()`** delivers one fix (or an error) and stops; don't also call `startUpdatingLocation()`.
- **Heading** (`startUpdatingHeading()`) needs a magnetometer: check `headingAvailable()`. On 27, set `manager.headingBody = view` (any `CLBodyIdentifiable`) so heading follows that view's orientation; `headingOrientation` is deprecated in 27 (use it only behind `#available`).
- **Geocoding**: `CLGeocoder` is deprecated in the 26 SDKs. Use MapKit (26+): `if let request = MKReverseGeocodingRequest(location: location) { let items = try await request.mapItems }` (both initializers are failable; results are `MKMapItem`, not `CLPlacemark`). Keep `CLGeocoder` behind `#available` for older targets. `CLPlacemark` is deprecated in the 27 SDK: use `MKMapItem` and its address types in models. Geocoding is rate-limited: one request per user action, cache results, never geocode every location update.
