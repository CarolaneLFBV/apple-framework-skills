# MKMapView (UIKit and AppKit)

**SDK Version:** `MKMapView`: iOS 3, macOS 10.9. `MKMarkerAnnotationView`, clustering (`clusteringIdentifier`): iOS 11. `preferredConfiguration` (`MKStandardMapConfiguration` and friends): iOS 16.

Use it for UIKit and AppKit apps, and in SwiftUI only for what `Map` can't do: clustering, custom tile overlays (`MKTileOverlay`), detailed annotation view control.

## Annotations

```swift
final class PlaceAnnotation: NSObject, MKAnnotation {
    let id: UUID
    let coordinate: CLLocationCoordinate2D
    let title: String?
    init(id: UUID, coordinate: CLLocationCoordinate2D, title: String?) {
        self.id = id; self.coordinate = coordinate; self.title = title
    }
}

final class MapController: NSObject, MKMapViewDelegate {
    func configure(_ mapView: MKMapView) {
        mapView.delegate = self
        mapView.register(MKMarkerAnnotationView.self,
                         forAnnotationViewWithReuseIdentifier: MKMapViewDefaultAnnotationViewReuseIdentifier)
        mapView.register(MKMarkerAnnotationView.self,
                         forAnnotationViewWithReuseIdentifier: MKMapViewDefaultClusterAnnotationViewReuseIdentifier)
    }

    func mapView(_ mapView: MKMapView, viewFor annotation: any MKAnnotation) -> MKAnnotationView? {
        guard annotation is PlaceAnnotation else { return nil }         // nil: default view (user location, clusters)
        let view = mapView.dequeueReusableAnnotationView(
            withIdentifier: MKMapViewDefaultAnnotationViewReuseIdentifier, for: annotation) as! MKMarkerAnnotationView
        view.clusteringIdentifier = "places"
        view.glyphImage = UIImage(systemName: "fork.knife")
        return view
    }

    func mapView(_ mapView: MKMapView, rendererFor overlay: any MKOverlay) -> MKOverlayRenderer {
        if let line = overlay as? MKPolyline {
            let renderer = MKPolylineRenderer(polyline: line)
            renderer.strokeColor = .systemBlue
            renderer.lineWidth = 5
            return renderer
        }
        return MKOverlayRenderer(overlay: overlay)
    }
}
```

## Rules

- **Always dequeue** annotation views; register classes once.
- **Update annotations by diffing**: add and remove only what changed (keep a dictionary by `id`); removing and re-adding everything flickers and loses selection.
- **Clustering**: give views a `clusteringIdentifier`; the map groups overlapping ones.
- **Every overlay needs a renderer** from `rendererFor`, or it isn't drawn.
- `MKMapViewDelegate` is `@MainActor`, so a type that conforms to it in its declaration is inferred `@MainActor`; don't touch the map from background tasks.
- `MKMapView.delegate` is weak: keep the controller or coordinator alive.
- Annotations whose coordinate changes need `@objc dynamic var coordinate` so the pin moves; `let` suits fixed pins.
- AppKit: use `NSImage(systemSymbolName:accessibilityDescription:)` and `NSColor` instead of `UIImage` and `UIColor`. `MKMapView` isn't available on watchOS; use SwiftUI `Map` there.
- **In SwiftUI**, wrap with `UIViewRepresentable`: create the map in `makeUIView`, use a `Coordinator` as the delegate, and update annotations by diffing in `updateUIView`.
- Set `showsUserLocation = true` only after location authorization.
