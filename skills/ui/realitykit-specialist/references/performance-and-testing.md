# Performance and testing

**SDK Version:** RealityKit Trace (Instruments): Xcode 15. `MeshInstancesComponent`: 26. `LevelOfDetailComponent`: 27.

## Budgets

- Keep triangle counts and draw calls low: merge static meshes, share materials, reuse meshes.
- **Instancing**: many copies of the same mesh with `MeshInstancesComponent` (26) instead of thousands of entities.
- **Level of detail**: `LevelOfDetailComponent` (27) switches meshes by distance or screen area.
- **Overdraw**: transparency is expensive; avoid large overlapping transparent surfaces.
- **Lights and shadows**: each dynamic light and shadow costs every frame.
- **Systems**: no allocations or hierarchy searches per frame.
- **Thermal state**: read `ProcessInfo.processInfo.thermalState` and observe `ProcessInfo.thermalStateDidChangeNotification`; at `.serious` or `.critical`, lower detail (more aggressive LOD, fewer lights, lower shadow quality). The change message is delivered off the main actor (an `AsyncMessage`): read `ProcessInfo.processInfo.thermalState` once before adding the observer, then hop to the main actor before touching entities (`await MainActor.run { … }`, or iterate `NotificationCenter.default.messages(of: ProcessInfo.self, for: .thermalStateDidChange)` in a `@MainActor` task).

## Profiling

- Instruments: **RealityKit Trace** template for frame time, rendering and system cost; Time Profiler for CPU.
- Xcode: RealityKit debug options (collision shapes, statistics) in the visionOS Simulator and on device.
- Profile on device: the Simulator doesn't reflect GPU or thermal behavior.

## Common failures

| Symptom | Likely cause |
| --- | --- |
| Tap or drag does nothing | Missing `InputTargetComponent` or `CollisionComponent` shapes, gesture not targeted to entities |
| Custom component missing after loading | Component or system not registered at launch |
| Content duplicated or flickers | Entities created in `update` instead of `make` |
| UI freezes while loading | Synchronous asset loading on the main actor |
| Component change has no effect | Modified a copy and didn't `components.set` it back |
| Anchored content never appears (visionOS) | Not in an immersive space; anchor target not found (plane classification or `minimumBounds` too strict) |
| Can't read an anchor transform or collide with anchored content | No `SpatialTrackingSession`, or authorization denied or usage description missing |
| Frame drops, device heats | Too many lights, shadows, transparent layers or entities; no LOD |
