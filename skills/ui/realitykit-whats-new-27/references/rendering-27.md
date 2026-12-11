# Rendering in 27

**SDK Version:** `SpotLightComponent.Shadow.lightSize` / `.quality` (`.low`, `.medium`, `.high`): 27, not tvOS (`SpotLightComponent.Shadow` itself predates 27). `SpotLightComponent.ProjectiveTexture`: 27 (Apple6 GPU family). `SpotLightComponent.SurroundingsLight`, `PointLightComponent.SurroundingsLight`: macOS, visionOS 27 only. `GaussianSplatComponent`, `GaussianSplatResource`: iOS, iPadOS, macOS, visionOS 27 (not Mac Catalyst, not tvOS; Apple7 GPU family or later). `LevelOfDetailComponent`: all RealityKit platforms 27.

## Soft shadows

`lightSize` and `quality` are unavailable on tvOS: wrap this code in `#if !os(tvOS)` (`#available` can't gate it).

```swift
var shadow = spotlight.components[SpotLightComponent.Shadow.self] ?? SpotLightComponent.Shadow()
shadow.lightSize = 0.7          // radius in meters (default 0.1); ignored when quality is .low (hard shadows)
shadow.quality = .medium        // .medium or .high for soft shadows; .high costs more
spotlight.components.set(shadow)
```

## Projective textures

Attach `SpotLightComponent.ProjectiveTexture(texture:)` to a spotlight to project a pattern (stained glass, caustics, stars). Requires the Apple6 GPU family; check it with `import Metal` and `MTLCreateSystemDefaultDevice()?.supportsFamily(.apple6) == true`.

## Physical space lighting (visionOS, macOS)

Add `SpotLightComponent.SurroundingsLight()` to a spotlight, or `PointLightComponent.SurroundingsLight()` to a point light (macOS and visionOS 27 only; not iOS or tvOS). It lets virtual light fall on the real room through the scene understanding mesh. Cost scales with the lit pixels: set `attenuationRadius` and the outer angle deliberately (defaults are often too large), and remove the component from non-essential lights as the thermal state rises.

## Gaussian splats

- Render captured scenes as 3D Gaussian splats: `let buffers = try GaussianSplatResource.BufferResource(count: n, position: pos, scale: scl, rotation: rot, opacity: op, sphericalHarmonics: (sh, .zero))` (the last argument is a descriptor and degree tuple), then `GaussianSplatComponent(GaussianSplatResource(buffers))`. Buffers are referenced, not copied: update them to animate splats.
- RealityKit doesn't load files: parse PLY, USD or your format yourself and fill `LowLevelBuffer`s; describe each property (position, scale, rotation, opacity, spherical harmonics) with a `GaussianSplatResource.BufferDescriptor` (format, stride, offset), interleaved or one buffer per property.
- Rotation is stored as (r, x, y, z), scalar first: don't copy `simd_quatf` memory directly. Half-precision formats are allowed.
- Check `MTLCreateSystemDefaultDevice()?.supportsFamily(.apple7) == true` (`import Metal`) before adding a `GaussianSplatComponent`, and fall back to a mesh otherwise.
- Scene lighting doesn't affect splats (they keep their captured lighting). A `GroundingShadowComponent` gives an approximate shadow.
- The `BufferResource` initializer throws above an internal splat limit: prune low-opacity splats and reduce count to cut overdraw.
- Observe `GaussianSplatEvents.RenderingChanged` (`isRenderingLimited`) to learn when the system limits rendering.

## Level of detail

```swift
LevelOfDetailComponent.addByCameraDistance(to: entity, levels: [
    (entities: [highDetail], maxDistance: 1.0),        // meters
    (entities: [mediumDetail], maxDistance: 5.0),
    (entities: [lowDetail], maxDistance: .infinity),   // last level covers any distance
])
```

For `addByCameraDistance`, `maxDistance` thresholds ascend (the last is `.infinity`); for `addByScreenArea(to:levels:)`, `minArea` thresholds descend, in 0…1 (for example 0.2, 0.1, 0.01); `addByResolutionMetric(to:levels:boundingBox:)` also takes a bounding box. Each method adds each level's entities as children of the target entity: don't parent them yourself. `levelSelection` can force a level manually.

## Thermal adaptation

Read `ProcessInfo.processInfo.thermalState` and observe `ProcessInfo.thermalStateDidChangeNotification`: at `.serious` or `.critical`, switch LOD sooner, lower shadow quality, shrink light radii, and drop surroundings lighting. The message is delivered off the main actor (an `AsyncMessage`): read `ProcessInfo.processInfo.thermalState` once before adding the observer, then hop to the main actor before touching entities (`await MainActor.run { … }`, or iterate `NotificationCenter.default.messages(of: ProcessInfo.self, for: .thermalStateDidChange)` in a `@MainActor` task).
