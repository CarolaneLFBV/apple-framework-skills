# Entities, components and systems

**SDK Version:** Custom `Component` and `System`: visionOS 1, iOS 13 (`System` iOS 15). `EntityQuery`, `QueryPredicate`: iOS 15, visionOS 1. `Entity.animate(_:body:completion:)`: 26.

RealityKit is an entity component system: **entities** are containers in a hierarchy, **components** hold data, **systems** run logic every frame on entities that match a query.

## Custom component and system

```swift
import RealityKit

struct SpinComponent: Component {
    var speed: Float = 1          // radians per second
}

struct SpinSystem: System {
    static let query = EntityQuery(where: .has(SpinComponent.self))

    init(scene: RealityKit.Scene) {}       // qualify: SwiftUI also declares Scene

    func update(context: SceneUpdateContext) {
        let dt = Float(context.deltaTime)
        for entity in context.entities(matching: Self.query, updatingSystemWhen: .rendering) {
            guard let spin = entity.components[SpinComponent.self] else { continue }
            entity.transform.rotation *= simd_quatf(angle: spin.speed * dt, axis: [0, 1, 0])
        }
    }
}

// Once, at app launch (before any RealityView appears):
SpinComponent.registerComponent()
SpinSystem.registerSystem()
```

## Rules

- **Register components and systems once at launch** (App `init`); unregistered components loaded from Reality Composer Pro are dropped.
- **Components are value types**: read, modify, then write back (`entity.components.set(component)`), or the change is lost.
- **Systems for per-frame work** (movement, AI, animation logic): scale by `deltaTime`; never use timers.
- **Keep queries narrow** and avoid allocating in `update`; systems run every frame.
- **Components for data the editor sets**: declare them in your Reality Composer Pro package (Codable components appear in the inspector).
- **Hierarchy**: transforms are relative to the parent; use `position(relativeTo:)`, `setPosition(_:relativeTo:)` and `convert` for world space. `nil` means world space.
- **Events**: subscribe with `content.subscribe(to:on:_:)` or `scene.subscribe` (collision began, animation ended, scene update) and keep the `EventSubscription` alive; cancel it when done.
- **Clone** loaded templates (`entity.clone(recursive: true)`) to place copies; don't reload the asset.
- Animate state changes with `Entity.animate(_:body:completion:)` (26) or `move(to:relativeTo:duration:)`.

## Physics

```swift
let ball = ModelEntity(mesh: .generateSphere(radius: 0.1), materials: [SimpleMaterial()])
let shape = ShapeResource.generateSphere(radius: 0.1)
ball.components.set(CollisionComponent(shapes: [shape]))
ball.components.set(PhysicsBodyComponent(shapes: [shape], mass: 0.5, material: .default, mode: .dynamic))
```

- Modes: `.dynamic` (simulated), `.static` (never moves), `.kinematic` (you move it; it pushes dynamic bodies).
- Trigger volumes: `CollisionComponent(shapes:mode: .trigger)` reports collisions without a physical response; subscribe to `CollisionEvents.Began`.
- Limit who collides with whom with `CollisionFilter` and `CollisionGroup`.
- Velocity: `PhysicsMotionComponent` (`linearVelocity`, `angularVelocity`) on dynamic bodies.
- Characters: `CharacterControllerComponent` and `entity.moveCharacter(by:deltaTime:relativeTo:collisionHandler:)` from a system.
- Physics simulates entities under the nearest `PhysicsSimulationComponent` (or the scene); keep real-world scale (meters, kilograms).
