# RealityView and loading

**SDK Version:** `RealityView`: visionOS 1, iOS 18, Mac Catalyst 18, macOS 15, tvOS 26. `Model3D`: visionOS 1 (iOS 18, macOS 15). Attachments (`attachments:` builder) and `ViewAttachmentComponent(rootView:)` (26): visionOS only. `Entity.Observable` (observing entities in SwiftUI): 26. `RealityViewLayoutOption`: 26.

```swift
// visionOS sample: attachments and glassBackgroundEffect are visionOS only.
import RealityKit
import RealityKitContent       // your Reality Composer Pro package
import SwiftUI

struct GardenView: View {
    @State private var selectedPlant: String?

    var body: some View {
        RealityView { content, attachments in
            // make: runs once. Load and add content here.
            do {
                let scene = try await Entity(named: "Garden", in: realityKitContentBundle)
                content.add(scene)
            } catch {
                // log it and add a placeholder entity
            }
            if let label = attachments.entity(for: "label") {
                label.position = [0, 0.3, 0]
                content.add(label)
            }
        } update: { content, attachments in
            // update: runs when SwiftUI state used here changes. Keep it cheap and idempotent.
            if let label = attachments.entity(for: "label") {
                label.isEnabled = selectedPlant != nil
            }
        } attachments: {
            Attachment(id: "label") {
                Text(selectedPlant ?? "").padding().glassBackgroundEffect()
            }
        }
    }
}
```

## Rules

- **`make` runs once**: load, build the hierarchy, and start subscriptions there. Don't create entities in `update`; find existing ones (`findEntity(named:)` or stored references) and change them.
- **`update` is driven by SwiftUI state** read inside it; keep work small. For per-frame changes, use a system.
- **Load asynchronously**: `try await Entity(named:in:)` / `ModelEntity(named:in:)` from the Reality Composer Pro bundle; handle the error (show a placeholder) instead of `try!`.
- **Keep references** to entities you change, in `@State` or a model, rather than searching the hierarchy every update.
- **`Model3D`** for a single read-only model with SwiftUI layout (`Model3D(named:bundle:) { phase in … }`), including loading and error phases.
- **iOS, macOS, tvOS**: `RealityView { content in … }` hands you `RealityViewCameraContent` and has no attachments; on iOS, set `content.camera = .spatialTracking` for AR.
- **Attachments (visionOS)** put SwiftUI views in the 3D scene; on visionOS 26, `ViewAttachmentComponent(rootView:)` creates them from code without the `attachments:` builder. In multiplatform targets, wrap attachment code in `#if os(visionOS)`.
- **SwiftUI ↔ entities**: on 26, entities are observable (`entity.observable`), so SwiftUI can react to transform and component changes; otherwise pass state through `@Observable` models.
- **Sizing (visionOS)**: volumes have a fixed size you choose (`.defaultSize(width:height:depth:in:)`); scale content to fit with `content.convert` or by computing bounds (`visualBounds(relativeTo:)`).
