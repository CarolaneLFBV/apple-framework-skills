# Search and geocoding

**SDK Version:** `MKLocalSearch`: iOS 6.1 (async `start()` wherever Swift concurrency is available). `MKLocalSearchCompleter`: iOS 9.3. `MKLocalPointsOfInterestRequest`: iOS 14. `MKGeocodingRequest`, `MKReverseGeocodingRequest`, `MKAddress`, `MKAddressRepresentations`, `MKMapItem.address`, `.addressRepresentations`, `.location`, `init(location:address:)`: iOS, macOS, watchOS, tvOS, visionOS 26. `CLGeocoder` and `MKPlacemark`-based `MKMapItem.placemark`: deprecated in the 26 SDKs.

## Search

```swift
func searchBakeries(near region: MKCoordinateRegion) async throws -> [MKMapItem] {
    let request = MKLocalSearch.Request()
    request.naturalLanguageQuery = "bakery"
    request.region = region
    request.resultTypes = .pointOfInterest
    request.pointOfInterestFilter = MKPointOfInterestFilter(including: [.bakery])
    return try await MKLocalSearch(request: request).start().mapItems
}
```

- **Type-ahead**: use `MKLocalSearchCompleter` (set `queryFragment` as the person types, read `results` in the delegate), then run an `MKLocalSearch(request: MKLocalSearch.Request(completion:))` for the chosen completion. Don't start a full search per keystroke.
- **Nearby without a query**: `MKLocalPointsOfInterestRequest(center:radius:)` with a category filter.
- Search results are biased to `region`; pass the visible region, not the whole world. Set `regionPriority = .required` (request or completer) to restrict results to the region.
- The completer already waits for typing to settle; feed it `queryFragment` without extra debouncing.
- Cancel the previous search (`cancel()`, or cancel the `Task`) when a new one starts.

## Geocoding (26)

```swift
func address(for location: CLLocation) async throws -> String? {
    guard let request = MKReverseGeocodingRequest(location: location) else { return nil }
    let item = try await request.mapItems.first
    return item?.addressRepresentations?.fullAddress(includingRegion: false, singleLine: true)
}

func coordinate(for text: String) async throws -> CLLocationCoordinate2D? {
    guard let request = MKGeocodingRequest(addressString: text) else { return nil }
    return try await request.mapItems.first?.location.coordinate
}
```

- Both initializers are **failable** (invalid input).
- Set `preferredLocale` for addresses in a specific language, and `region` on `MKGeocodingRequest` to bias forward geocoding (it defaults to the whole world).
- **Display addresses with `MKAddressRepresentations`**: `fullAddress(includingRegion:singleLine:)`, `cityName`, `cityWithContext(_:)`, `regionName`. Don't assemble addresses from components: formats differ by country.
- `MKAddress` (`fullAddress`, optional `shortAddress`) comes with search and geocoding results; create one with `MKAddress(fullAddress:shortAddress:)` (failable) for items you build.
- **Before 26**, use `CLGeocoder` (one request at a time per geocoder, results as `CLPlacemark`); gate the new API with `#available(iOS 26, *)`.

## Rules

- **Rate limits**: search, geocoding and directions are throttled; over the limit they fail with `MKError.Code.loadingThrottled` (legacy `CLGeocoder` used `CLError.network`). Show a retry state, don't retry in a loop. One request per user action, cache by coordinate (rounded) or query.
- Don't geocode in the background or for every location update.
- Handle empty results and errors in the UI ("No results"), not with a crash on `.first!`.
