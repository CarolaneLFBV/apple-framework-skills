# Cloth simulation and navigation meshes

**SDK Version:** Cloth (`ClothSimulationComponent`, `ClothBodyComponent`, `ClothColliderComponent`, `ClothMeshResource`): treat as iOS, iPadOS, visionOS 27 only (`ClothBodyComponent` lists macOS, but the simulation, mesh and collider types don't); exclude other platforms with `#if`. Navigation (`NavigationMeshResource`, `NavigationMeshComponent`, `NavigationComponent`, `NavigationController`): iOS, iPadOS, Mac Catalyst, macOS, tvOS, visionOS 27.

## Cloth

A cloth body is a set of particles (the vertices of a simulation mesh) connected by constraints. Set up the hierarchy:

```
- scene
  - simulationRoot (ClothSimulationComponent: materials, solver settings, gravity, time step)
    - curtain (ClothBodyComponent + ModelComponent)
    - table   (ClothColliderComponent)
```

- `ClothBodyComponent(mesh:meshDraping:)` takes a `ClothMeshResource` (the **simulation** mesh) and an optional pre-draped pose. The `ModelComponent` mesh is the **visual** mesh and follows the simulation (unless it's a `LowLevelMesh`; read the deformed result from `visualMesh`).
- Use a separate, lighter simulation mesh than the visual mesh for quality and performance.
- Material properties (stiffness, friction) live in the simulation component and are referenced by name from bodies (`materialNames`) and colliders.
- Other controls: `mass`, `externalForces` (per particle, in newtons), `targetShapes`, `inflationConstraint` for watertight inflatables, collision filters and groups, `resetDeformation(entity:)`.

**Pinning**: set particles to kinematic so they follow the entity transform instead of the simulation:

```swift
let pinPosition = pin.position(relativeTo: curtain)   // cloth entity's local space
let sphere = ClothSphereShape(radius: 0.05)
let vertices = clothMesh.vertices(in: .sphere(sphere), center: pinPosition)
clothBody.motionTypes.set(vertexIndices: vertices, value: .kinematic)
curtain.components.set(clothBody)            // components are values: write it back
```

## Navigation meshes

- `NavigationMeshResource` holds walkable geometry, labeled areas with flags, and off-mesh connections (ladders, bridges). Build it in Reality Composer Pro 3 and load it with `try await NavigationMeshResource(named:in:)`, or create it in code with `try await NavigationMeshResource(mesh:offMeshConnections:configuration:)`.
- **Put the mesh in the scene** with `NavigationMeshComponent(navigationMeshes: [navMesh])` on an entity in the scene; without it, paths always come back `nil`. `NavigationComponent.layer` selects a mesh by its layer; if nil, the first mesh is used.
- `NavigationComponent(layer:filter:)` makes an entity a navigation agent; the filter includes or excludes areas by flag and sets area costs.
- `NavigationController(entity:)` computes paths; the entity must already have a `NavigationComponent` or the initializer throws:

```swift
let navigator = try NavigationController(entity: character)
guard let path = await navigator.computePath(from: start, to: goal) else {
    return                                   // nil: no valid path
}
if path.isEmpty { return }                   // already at the destination
for node in path {
    switch node.category {
    case .meshPoint: waypoints.append(node.position)
    case .offMeshConnection: break           // play a climb or jump animation
    }
}
```

`computePath(to:)` starts from the entity's own position; for fire-and-forget pathfinding, use `requestPath(to:)` and read `pathfindStatus` / `currentPath`.

Move the agent along waypoints in a system, not with one long animation, so it can react to changes.
