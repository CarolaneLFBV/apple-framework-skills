# Directions and Look Around

**SDK Version:** `MKDirections`: iOS 7 (async `calculate()` / `calculateETA()` wherever Swift concurrency is available). `MKDirectionsTransportType.cycling`: symbol declared since iOS 14, macOS 11, watchOS 7, tvOS 14; MapKit cycling directions and ETAs were announced with the 26 SDKs. Look Around: `MKLookAroundSceneRequest` iOS 16, macOS 13 (not tvOS or watchOS); SwiftUI `LookAroundPreview` iOS 17, macOS 14 (not visionOS).

## Routes

```swift
func route(from start: MKMapItem, to end: MKMapItem) async throws -> MKRoute? {
    let request = MKDirections.Request()
    request.source = start
    request.destination = end
    request.transportType = .walking          // .automobile, .walking, .transit (ETA only), .cycling
    request.requestsAlternateRoutes = false
    return try await MKDirections(request: request).calculate().routes.first
}
```

Draw it with `MapPolyline(route).stroke(.blue, lineWidth: 6)` inside `Map`, and frame it with `position = .rect(route.polyline.boundingMapRect)`.

- **Check `route.transportType`** on results: a cycling request can come back with another type where cycling isn't supported.
- **Transit** gives ETAs (`calculateETA()`), not drawable routes.
- `MKRoute` has `distance`, `expectedTravelTime`, `steps` (instructions with polylines), `advisoryNotices`.
- Format distances and times with `Measurement` / `Duration` formatters, respecting the person's locale.
- Directions are rate-limited: recalculate when the start or end changes meaningfully, not on every location update. For turn-by-turn navigation, hand off to Maps.

## Opening Maps

`item.openInMaps(launchOptions: [MKLaunchOptionsDirectionsModeKey: MKLaunchOptionsDirectionsModeDriving], from: scene, completionHandler: nil)` (the scene-aware, non-blocking variant; modes include `MKLaunchOptionsDirectionsModeCycling`), or `MKMapItem.openMaps(with: [start, end], launchOptions:from:completionHandler:)`. Not available on tvOS.

## Look Around

```swift
@State private var scene: MKLookAroundScene?

Group {
    if scene != nil {
        LookAroundPreview(scene: $scene)          // binding form: follows scene changes
            .frame(height: 180)
    }
}
.task(id: item) {
    scene = try? await MKLookAroundSceneRequest(mapItem: item).scene
}
```

Coverage is limited: `scene` is `nil` where there's no imagery; hide the preview then.
