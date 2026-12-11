# Input and anchoring

**SDK Version:** `InputTargetComponent`: visionOS 1, iOS 18. `CollisionComponent`: iOS 13, macOS 10.15, visionOS 1. `HoverEffectComponent`: visionOS 1, iOS 18, macOS 15 (not tvOS). `targetedToEntity` / `targetedToAnyEntity` gestures: visionOS 1, iOS 18, macOS 15. `GestureComponent`: 26, all RealityKit platforms. `ManipulationComponent`: visionOS 26 only. `SpatialTrackingSession`: visionOS 2, iOS 18. `AnchorEntity`: all.

## Making entities interactive

An entity receives input only if it has **both** an `InputTargetComponent` and a `CollisionComponent` (with shapes).

```swift
let model = try await ModelEntity(named: "Lamp", in: realityKitContentBundle)
model.components.set(InputTargetComponent())
model.generateCollisionShapes(recursive: true)            // or set CollisionComponent with simple shapes
model.components.set(HoverEffectComponent())               // visionOS gaze/hover feedback

// In the SwiftUI view that hosts the RealityView:
.gesture(
    TapGesture().targetedToAnyEntity().onEnded { value in
        select(value.entity)
    }
)
```

- Prefer simple collision shapes (box, sphere, capsule) over generated mesh shapes for performance.
- Drag: `DragGesture().targetedToEntity(entity)` and convert the location with `guard let parent = value.entity.parent else { return }`, then `value.convert(value.location3D, from: .local, to: parent)` (`location3D` is visionOS only; on iOS and macOS, use `value.location` and the 2D `convert` overloads).
- On visionOS 26 (`#if os(visionOS)`: `#available` can't gate a visionOS-only symbol in a multiplatform target), `ManipulationComponent` gives system-style 6DOF grab, move and rotate (set it up with `ManipulationComponent.configureEntity(_:hoverEffect:allowedInputTypes:collisionShapes:)`). It writes the entity's transform directly: apply your own transforms to a child entity. `GestureComponent` attaches SwiftUI gestures to individual entities.
- Give interactive content a minimum size and hover feedback; people point with their eyes on visionOS.

## Anchoring

- **visionOS**: in an immersive space, use `AnchorEntity(.plane(.horizontal, classification: .table, minimumBounds: [0.3, 0.3]))`, `.hand(.left, location: .palm)`, `.head`, or world anchors. To read anchor transforms, run a `SpatialTrackingSession` with the needed capabilities (`.plane`, `.hand`) and request authorization.
- On visionOS, don't copy a session-provided anchor transform onto rendered entities (it lags one frame): parent content under the `AnchorEntity`, and use transforms only for collisions or gestures. Check the unavailable capabilities that `run(_:)` returns.
- **iOS / iPadOS**: `RealityView` with `content.camera = .spatialTracking` or `ARView`, and `AnchorEntity(plane:)` / image anchors.
- iOS spatial tracking needs `NSCameraUsageDescription` in Info.plist.
- Hand and world-sensing data need usage descriptions (`NSHandsTrackingUsageDescription`, `NSWorldSensingUsageDescription`) and are available only in immersive spaces on visionOS.
- Anchored content follows the anchor; don't fight it by setting world transforms every frame.
