# Changes in the 27 SDKs

**SDK Version:** iOS, iPadOS, Mac Catalyst, macOS, watchOS, tvOS, visionOS 27 (per symbol below).

| Change | Availability | What to do |
| --- | --- | --- |
| `CLLocationUpdate.LiveConfiguration.maritime` | All platforms 27 | Use for vessels on water, including at anchor; fall back to `.otherNavigation` before 27 |
| `CLLocationManager.headingBody: (any CLBodyIdentifiable)?` and `CLBodyIdentifiable` (UIView conforms) | iOS, iPadOS, Mac Catalyst, macOS, watchOS 27 (protocol on all platforms) | Set `manager.headingBody = view` so heading is computed relative to the top of that view, following rotation, Stage Manager, Split View and which display is in use on iPhone Duo. When set, `headingOrientation` is ignored |
| `CLLocationManager.headingOrientation` deprecated | 27 | Keep it only behind `#available` for older targets |
| `CLPlacemark` deprecated | 27 (check the SDK headers for the exact version per platform) | Use `MKMapItem`, `MKAddress` and `MKAddressRepresentations` from MapKit (26) for addresses; don't store `CLPlacemark` in models |

```swift
let config: CLLocationUpdate.LiveConfiguration
if #available(iOS 27, macOS 27, watchOS 27, tvOS 27, visionOS 27, *) {
    config = .maritime
} else {
    config = .otherNavigation
}
```
