# Rendering, animation and audio

**SDK Version:** `UnlitMaterial`: iOS 13. `PhysicallyBasedMaterial`: iOS 15. `ShaderGraphMaterial`: visionOS 1, iOS 18. Point, directional and spot lights with `DynamicLightShadowComponent` on visionOS: visionOS 2. `ImageBasedLightComponent`: visionOS 1. `SpatialAudioComponent`, `AmbientAudioComponent`, `ChannelAudioComponent`: visionOS 1. `ReverbComponent`: visionOS 2, iOS 18, macOS 15, tvOS 26.

## Materials

- Author materials in Reality Composer Pro (Shader Graph) and load them with the entity; in code, use `PhysicallyBasedMaterial` (base color, roughness, metallic, normal) or `UnlitMaterial` for UI-like content.
- Load textures asynchronously (`try await TextureResource(named:)`) and share materials between entities.
- Use `OpacityComponent` for fades rather than changing material alpha every frame.

## Lighting

- visionOS lights content from the person's surroundings automatically; add an `ImageBasedLightComponent` and `ImageBasedLightReceiverComponent` for consistent studio lighting.
- Dynamic lights cost performance; use few, limit `attenuationRadius`, and enable shadows only where they matter. Add `GroundingShadowComponent` so objects look placed.
- 27 adds soft shadows, projective textures and physical space lighting: see realitykit-whats-new-27.

## Animation

- Play animations from the asset: `entity.availableAnimations`, `entity.playAnimation(_:transitionDuration:startsPaused:)`; keep the returned controller to pause or stop.
- Procedural motion in a system; simple transitions with `move(to:)` or `Entity.animate` (26).
- Keep motion comfortable on visionOS: avoid moving large content toward the person or rotating the world.

## Audio

- Spatial sound from an entity: `SpatialAudioComponent` (with `directivity`) and `entity.playAudio(resource)`; load with `AudioFileResource(named:)` asynchronously.
- Background sound: `AmbientAudioComponent` or `ChannelAudioComponent`.
- Reverb presets (`ReverbComponent(reverb: .preset(.concertHall))`) apply only in progressive or full immersive spaces on visionOS; the system uses the room's acoustics otherwise.
