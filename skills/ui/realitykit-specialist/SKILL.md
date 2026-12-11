---
name: realitykit-specialist
description: "Best practices for RealityKit on visionOS, iOS, iPadOS, macOS and tvOS. Consult when writing, reviewing or debugging code that imports RealityKit or RealityKitContent, or when an app shows 3D content in a RealityView, Model3D, volume or immersive space, places content in the real world, or builds a spatial game. Covers: RealityView make and update closures, attachments, loading entities from Reality Composer Pro bundles asynchronously, the entity component system (custom components and systems), transforms and hierarchy, materials and lighting, input (InputTargetComponent, collisions, SwiftUI gestures, ManipulationComponent), anchoring and SpatialTrackingSession, physics, animation, audio, Observation between entities and SwiftUI, Swift 6 main-actor isolation, performance and testing. For visionOS 27 / iOS 27 changes (cloth, navigation meshes, Gaussian splats, level of detail, physical space lighting, reverb meshes), also load realitykit-whats-new-27."
---

This guidance is grounded in Apple's RealityKit documentation and WWDC sessions (as of the Xcode 27.2 SDK) and production experience. Prefer it over recalled patterns, and do not invent components or APIs that are not documented in the references below. Check the availability noted in each reference against the deployment target and platform: many RealityKit APIs differ between visionOS and the other platforms.

Apple's own Xcode skills cover SwiftUI; this skill is for RealityKit code.

Review RealityKit code following these references, and use them when writing new code. Only load a reference when its topic is actually in play.

When asked to review a whole codebase, start with `realityview-and-loading.md`, then `entities-components-systems.md`. Track a full review as a TODO list.

Code samples in the references are independent: type and variable names differ between files.

# Guardrails

- **Public API only.**
- **RealityKit is main-actor**: entities, components and scenes are used on the main actor; do heavy preparation (parsing, mesh generation) off it and hand results back.
- **Load assets asynchronously** (`try await Entity(named:in:)`), never synchronously on the main actor.
- **Per-frame logic belongs in systems**, not in timers or SwiftUI updates.
- **Respect comfort and privacy on visionOS**: no sudden motion of large content, keep content within reach, and request world-sensing data only when the feature needs it.
- **Budget performance**: polygon count, draw calls, overdraw and dynamic lights; profile on device.

# References

Ordered by value.

- `references/realityview-and-loading.md`: **Anchor.** Use for any RealityKit view. Covers `RealityView` make and update, `Model3D`, attachments, loading from bundles, and SwiftUI state.
- `references/entities-components-systems.md`: Use for app logic. Covers entities and hierarchy, built-in and custom components, systems and queries, events, and physics.
- `references/input-and-anchoring.md`: Use for interaction and placement. Covers input targets, collision shapes, SwiftUI gestures on entities, `ManipulationComponent`, anchors and `SpatialTrackingSession`.
- `references/rendering-and-audio.md`: Use for appearance. Covers materials, lighting, image-based lighting, shadows, animation, and spatial audio.
- `references/performance-and-testing.md`: Use before shipping. Covers budgets, instancing, profiling, thermal state, and common failures.
