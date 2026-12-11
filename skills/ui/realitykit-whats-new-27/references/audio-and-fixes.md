# Audio and resolved issues

**SDK Version:** `ReverbMeshResource`, `Reverb.simulated(mesh:materials:)`, `Audio.Material`, `Audio.Absorption`, `Audio.Scattering`: 27 (check each symbol's platforms). `ReverbComponent`: visionOS 2, iOS 18, Mac Catalyst 18, macOS 15, tvOS 26.

## Reverb meshes

Model how a virtual room sounds instead of using a preset:

```swift
let mesh: ReverbMeshResource = .shoebox(size: [5, 4, 6])          // width, height, depth in meters
let reverb: Reverb = .simulated(mesh: mesh, materials: [.dryWall])
room.components.set(ReverbComponent(reverb: reverb))
```

- Materials: presets (`.dryWall`, `.carpet`, …), adjusted with `.scalingAbsorption { frequency in … }`, or custom with `Audio.Material(name:absorption:scattering:)`: `Audio.Absorption` and `Audio.Scattering` each accept 10 octave-band coefficients (31.5 Hz to 16 kHz), a `[Float: Float]` frequency/coefficient dictionary (RealityKit extrapolates), or `.uniform(_:)`.
- Keep reverb meshes under about 1000 polygons. On iOS and macOS, only one `ReverbComponent` is active per view.
- Several simulated reverb components can describe one room (walls, floor, ceiling); only one preset is active, and a preset takes priority over simulated reverb.
- On visionOS, custom reverb applies only in progressive or full immersive spaces; the Shared Space and mixed immersion use the system's simulation of the real room.

## Resolved issues (27)

- MaterialX 1.39 nodes that weren't supported now work.
- `ComputeGraphComponent`s stored in a Reality file render when loaded.
- `OpacityComponent` on entities with opaque materials no longer makes `RealityRenderer` show interior surfaces.
- Splats rendered by `GaussianSplatComponent` no longer go missing after moving offscreen and back.
- The `realitykit_hair_surfaceshader` Shader Graph node supports `DiffuseLightProbeGroupComponent`.
- USDKit can read and author all attribute types, including arrays, vectors, matrices and quaternions.
