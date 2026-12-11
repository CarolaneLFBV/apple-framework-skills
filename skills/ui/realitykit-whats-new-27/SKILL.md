---
name: realitykit-whats-new-27
description: "What changed in RealityKit with the visionOS 27, iOS 27, iPadOS 27, macOS 27 and tvOS 27 SDKs. Consult when building RealityKit content with Xcode 27: cloth, pathfinding, Gaussian splats, level of detail, soft shadows, projected light textures, lighting the real room, or custom acoustics. Covers: ClothSimulationComponent, ClothBodyComponent and ClothColliderComponent with pinning; NavigationMeshResource, NavigationMeshComponent, NavigationComponent and NavigationController; GaussianSplatComponent and GaussianSplatResource; LevelOfDetailComponent; SpotLightComponent.Shadow soft shadows, ProjectiveTexture, SpotLightComponent and PointLightComponent SurroundingsLight; ReverbMeshResource and simulated reverb with audio materials; thermal-state adaptation; resolved issues. Use with realitykit-specialist."
---

This guidance covers the RealityKit changes in the 27 SDKs (as of Xcode 27.2), grounded in Apple's documentation and WWDC26 session 279 "Explore advances in RealityKit". Do not invent APIs beyond those listed in the references. Gate OS versions with `if #available(visionOS 27, iOS 27, macOS 27, tvOS 27, *)`, but `#available` can't gate a symbol that is unavailable on a platform: exclude those at compile time with `#if` (`#if os(visionOS) || os(macOS)` for `SurroundingsLight`; `#if (os(iOS) && !targetEnvironment(macCatalyst)) || os(visionOS) || os(macOS)` for Gaussian splats; `#if (os(iOS) && !targetEnvironment(macCatalyst)) || os(visionOS)` for cloth; `#if !os(tvOS)` for `SpotLightComponent.Shadow.lightSize` / `.quality`; `os(iOS)` is also true on Mac Catalyst).

For general RealityKit guidance, load the realitykit-specialist skill.

# Guardrails

- **Check platform availability per feature**: navigation and LOD are on every RealityKit platform; treat cloth as iOS, iPadOS and visionOS only; Gaussian splats aren't on tvOS or Mac Catalyst; soft-shadow controls aren't on tvOS; physical space lighting is visionOS and macOS only.
- **These features cost performance**: profile on device, watch the thermal state, and scale back (LOD, shadow quality, light radius) when it rises.
- **Author in Reality Composer Pro 3 when possible** (navigation meshes, light baking, cloth setup); use code for dynamic cases.

# References

Ordered by value.

- `references/cloth-and-navigation.md`: **Anchor** for interactive scenes. Covers cloth simulation setup, pinning and collisions, and navigation meshes and pathfinding.
- `references/rendering-27.md`: Use for visual features. Covers soft shadows, projective textures, physical space lighting, Gaussian splats, level of detail and thermal adaptation.
- `references/audio-and-fixes.md`: Use for custom acoustics and when debugging. Covers reverb meshes, audio materials, and resolved issues.
