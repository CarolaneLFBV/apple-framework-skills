---
name: mapkit-specialist
description: "Best practices for MapKit on iOS, iPadOS, macOS, watchOS, visionOS and tvOS. Consult when writing, reviewing or debugging code that imports MapKit or GeoToolbox, or when an app shows a map, pins, routes or place details, searches for places, geocodes addresses, or opens Apple Maps. Covers: SwiftUI Map with MapCameraPosition, Marker, Annotation, UserAnnotation, overlays, MapStyle, map controls, selection, camera changes and MapReader; MKMapView in UIKit and AppKit; MKLocalSearch, MKLocalSearchCompleter, points of interest; MKGeocodingRequest and MKReverseGeocodingRequest (26, replacing CLGeocoder), MKAddress and MKAddressRepresentations; MKMapItem identifiers, place cards (mapItemDetailSheet), GeoToolbox PlaceDescriptor; MKDirections including cycling, ETAs, Look Around; opening Maps; performance with many annotations and clustering; testing. No MapKit API changes in the 27 SDK."
---

This guidance is grounded in Apple's MapKit documentation (as of the Xcode 27.2 SDK; MapKit's latest additions are in the 26 SDKs, and no 27 changes were found in the documentation) and production experience. Prefer it over recalled patterns, and do not invent APIs that are not documented in the references below. Check the availability noted in each reference against the deployment target.

Review MapKit code following these references, and use them when writing new code. Only load a reference when its topic is actually in play.

When asked to review a whole codebase, start with `swiftui-map.md` (or `mkmapview.md` for UIKit and AppKit), then search and geocoding. Track a full review as a TODO list.

Code samples in the references are independent: type and variable names differ between files.

# Guardrails

- **Public API only.**
- **Prefer SwiftUI `Map`** (iOS 17) in SwiftUI apps; wrap `MKMapView` only for what `Map` can't do (custom tile overlays, fine-grained clustering, older targets).
- **Network services are rate-limited** (search, geocoding, directions): one request per user action, debounce typing, cache results, never call them per location update.
- **Showing the user's location needs Core Location authorization**: see the core-location-specialist skill.
- **Most MapKit request and result types aren't `Sendable`** (`MKMapItem`, `MKRoute`, `MKLocalSearch.Response`, `MKLookAroundScene`): keep map, search and directions work on the main actor (annotate service protocols `@MainActor`), or convert results to your own `Sendable` structs (id, name, coordinate, `identifier.rawValue`) before they cross actors. `PlaceDescriptor` is `Sendable`.
- **Keep identifiers, not data**: store `MKMapItem.Identifier` values (iOS 18) for places, and fetch details when needed; place data changes.

# References

Ordered by value.

- `references/swiftui-map.md`: **Anchor.** Use for any SwiftUI map. Covers `Map` initializers, camera position, markers and annotations, overlays, styles, controls, selection, camera change events, and `MapReader`.
- `references/search-and-geocoding.md`: Use for finding places. Covers `MKLocalSearch`, the completer for type-ahead, points of interest, and forward and reverse geocoding with `MKAddress` and address representations.
- `references/places.md`: Use for place details and identity. Covers `MKMapItem` (26 properties), identifiers, place cards, selecting map features, and GeoToolbox `PlaceDescriptor`.
- `references/directions-and-look-around.md`: Use for routes and street imagery. Covers `MKDirections`, transport types, ETAs, drawing routes, opening Maps, and Look Around.
- `references/mkmapview.md`: Use for UIKit or AppKit maps. Covers the delegate, annotation views and reuse, clustering, overlays, and wrapping in SwiftUI.
- `references/testing-and-debugging.md`: Use when maps, search or routes misbehave.
