# Places: map items, identifiers, place cards

**SDK Version:** `MKMapItemRequest`: iOS 16; `MKMapItem.Identifier`, `identifier`, `alternateIdentifiers`, `MKMapItemRequest(mapItemIdentifier:)`, place cards (`mapItemDetailSheet(item:displaysMap:)`, `mapItemDetailSelectionAccessory(_:)`, `MKMapItemDetailViewController`): iOS 18, macOS 15, visionOS 2. GeoToolbox `PlaceDescriptor`, `MKMapItemRequest(placeDescriptor:)`: 26.

## Map items

- An `MKMapItem` is a place: `name`, `location` (26), `address` and `addressRepresentations` (26), `phoneNumber`, `url`, `pointOfInterestCategory`, `timeZone`, `identifier` (iOS 18).
- On 26, create items with `MKMapItem(location:address:)`; `init(placemark:)` and `placemark` are deprecated.

## Identifiers

Store a place's `identifier.rawValue` instead of its name and coordinate, and fetch fresh details later:

```swift
func refresh(placeID: String) async throws -> MKMapItem? {
    guard let id = MKMapItem.Identifier(rawValue: placeID) else { return nil }
    return try await MKMapItemRequest(mapItemIdentifier: id).mapItem
}
```

Identifiers are stable over a place's lifetime; when places merge, the old identifier appears in `alternateIdentifiers`.

## Place cards (iOS 18)

```swift
struct PlaceButton: View {
    let item: MKMapItem
    @State private var shown: MKMapItem?

    var body: some View {
        Button(item.name ?? "Place") { shown = item }
            .mapItemDetailSheet(item: $shown, displaysMap: true)   // true when no map is on screen
    }
}
```

- Inside a `Map` with a selection binding, put `.mapItemDetailSelectionAccessory(.automatic)` (or `.callout`, `.sheet`, `.caption`) on content made from a map item, such as `Marker(item:)`, to show the card when it's selected (iOS 18, macOS 15, visionOS 2).
- UIKit and AppKit: `MKMapItemDetailViewController`.
- Selecting the map's own points of interest returns a `MapFeature`; get its item with `MKMapItemRequest(feature:)`.

## GeoToolbox (26)

`PlaceDescriptor` describes a place with representations (`.coordinate(_:)`, `.address(_:)`, `.deviceLocation(_:)`), a `commonName`, and optional `supportingRepresentations` such as `.serviceIdentifiers(["com.apple.maps": id])`. Create one from a map item with `PlaceDescriptor(item:)` (failable). Use it to exchange places with other mapping services or App Intents; it is `Codable` and `Sendable`.

```swift
import GeoToolbox
import MapKit

let descriptor = PlaceDescriptor(
    representations: [.coordinate(CLLocationCoordinate2D(latitude: 48.8584, longitude: 2.2945))],
    commonName: "Eiffel Tower"
)
let appleMapsID = descriptor.serviceIdentifier(for: "com.apple.maps")
let item = try await MKMapItemRequest(placeDescriptor: descriptor).mapItem   // resolve back to a map item
```
