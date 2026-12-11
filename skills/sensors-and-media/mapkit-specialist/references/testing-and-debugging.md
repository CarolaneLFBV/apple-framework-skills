# Testing and debugging

**SDK Version:** all supported MapKit versions.

- **Simulator**: maps, search and geocoding work with a network connection; simulate the user location with Features › Location or a GPX file.
- **Previews**: use fixed coordinates and fake `MKMapItem`s (`MKMapItem(location:address:)` on 26); don't call search services from previews.
- **Hide network services behind a protocol** (search, geocoding, directions) so view models can be tested without MapKit's servers; keep that protocol `@MainActor` or return your own `Sendable` types, since `MKMapItem` isn't `Sendable`.

## Common failures

| Symptom | Likely cause |
| --- | --- |
| Blank or gray map | No network, a MapKit outage, or the map has a zero frame |
| User location dot missing | No location authorization, or `UserAnnotation`/`showsUserLocation` not set |
| Search or geocoding fails intermittently | Throttled (`MKError.loadingThrottled`): too many requests, searching per keystroke |
| Overlay not drawn (UIKit) | `rendererFor` doesn't return a renderer for that overlay type |
| Map slow with many pins | Hundreds of SwiftUI `Annotation` views; use `Marker`, filter to the visible region, or cluster with `MKMapView` |
| Camera jumps back | `position` reset on each view update; keep it in `@State` and set it only on intent |
| Selection never fires | Content not tagged, or the tag type differs from the selection type |
| Deprecation warnings on 26 | `CLGeocoder`, `MKPlacemark`; move to `MKGeocodingRequest`, `MKReverseGeocodingRequest`, `MKAddress` |
