# SwiftUI Map

**SDK Version:** `Map` with `MapContentBuilder`, `MapCameraPosition`, `Marker`, `Annotation`, `UserAnnotation`, `MapCircle`, `MapPolygon`, `MapPolyline`, `mapStyle`, `mapControls`, `onMapCameraChange`, `MapReader`: iOS 17, macOS 14, watchOS 10, tvOS 17, visionOS 1. `MapSelection` and selection of map features together with your own values, place cards: iOS 18.

```swift
import SwiftUI
import MapKit

struct Place: Identifiable, Hashable {
    let id: UUID
    let name: String
    let coordinate: CLLocationCoordinate2D
    static func == (a: Place, b: Place) -> Bool { a.id == b.id }
    func hash(into h: inout Hasher) { h.combine(id) }
}

struct PlacesMap: View {
    let places: [Place]
    @State private var position: MapCameraPosition = .automatic     // fits the content
    @State private var selection: Place.ID?
    @State private var visibleRegion: MKCoordinateRegion?

    var body: some View {
        Map(position: $position, selection: $selection) {
            UserAnnotation()
            ForEach(places) { place in
                Marker(place.name, systemImage: "fork.knife", coordinate: place.coordinate)
                    .tint(.orange)
                    .tag(place.id)
            }
        }
        .mapStyle(.standard(elevation: .realistic, pointsOfInterest: .excludingAll))
        .mapControls {
            MapUserLocationButton()
            MapCompass()
            MapScaleView()
        }
        .onMapCameraChange(frequency: .onEnd) { context in
            visibleRegion = context.region          // e.g. to search "in this area"
        }
    }
}
```

## Camera

- `MapCameraPosition` values: `.automatic` (fit content), `.userLocation(fallback:)`, `.region(_:)`, `.rect(_:)`, `.item(_:)`, `.camera(_:)`.
- **Bind `position`** to move the camera from code (`withAnimation { position = .region(r) }`); read where the person moved it with `onMapCameraChange`, not from the binding: after the person moves the map, the bound value has `positionedByUser == true` and no region or camera.
- `onMapCameraChange(frequency: .onEnd)` for searches and data loading; `.continuous` only for cheap work.
- Limit panning and zoom with `bounds: MapCameraBounds(centerCoordinateBounds:minimumDistance:maximumDistance:)`.

## Content

- **`Marker`**: the system balloon, cheap and accessible; use it by default.
- **`Annotation`**: a custom SwiftUI view at a coordinate; keep it small. Hundreds of `Annotation` views are slow: use `Marker`, filter to the visible region, or use `MKMapView` with clustering.
- Overlays: `MapCircle`, `MapPolygon`, `MapPolyline` (also from an `MKRoute`), styled with `.stroke` and `.foregroundStyle`.
- `UserAnnotation()` shows the location dot (needs location authorization).

## Selection

- Tag content with `.tag(_:)` and bind `selection` to the tag type.
- `Binding<MapFeature?>` selects the map's own points of interest; iOS 18's `MapSelection<Value>` lets one binding select either your items or map features.
- `mapFeatureSelectionDisabled { _ in true }` turns off feature selection.

## Styles and controls

- Styles: `.standard`, `.imagery`, `.hybrid`, each with elevation and point-of-interest options.
- Controls inside `mapControls` are placed by the system; standalone controls (`MapUserLocationButton(scope:)`) need `.mapScope(_:)` on a shared namespace.

## MapReader

`MapReader { proxy in Map { … }.onTapGesture { point in proxy.convert(point, from: .local) } }` converts between screen points and coordinates (dropping a pin where the person taps).

## Rules

- `CLLocationCoordinate2D` isn't `Hashable` or `Equatable`: give your model an `id`, as above.
- Keep the map's content derived from model state; don't recreate the whole map on each change.
- Respect Dark Mode and Dynamic Type in custom annotations; add accessibility labels to `Annotation` content.
