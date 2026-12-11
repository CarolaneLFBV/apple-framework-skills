# Models

**SDK Version:** iOS 17, macOS 14 and later. `#Unique`, `#Index`, `.preserveValueOnDeletion`: iOS 18, macOS 15. Inheritance: iOS 26, macOS 26.

`@Model` turns a class into a persistent, `Observable` model. Every stored, non-computed property is persisted if its type is supported.

## Supported property types

- Primitives: `Bool`, `Int` and sized integers, `Double`, `Float`, `Decimal`, `String`, `Date`, `Data`, `URL`, `UUID`.
- Optionals and arrays of supported types.
- Your own `Codable` structs and enums: SwiftData stores their properties as part of the model.
- Other `@Model` types, alone or in collections: these become relationships.

A `Codable` value type that contains a **class** (one that is not a `@Model`) crashes at runtime with "Class property within Persisted Struct/Enum is not supported". Use a value type, a relationship to a `@Model`, or, with a deployment target of iOS 27, `@Attribute(.codable)` (see the whats-new skill).

## Rules

- **Models are classes, marked `@Model`, with an initializer that sets every stored property.** In projects whose Default Actor Isolation is `MainActor` (Xcode 26+ templates), declare them `@Model nonisolated final class` (see `concurrency.md`).
- **`@Transient` and computed properties are not stored.** A `@Transient` property needs a default value; its value is lost whenever the model is reloaded from the store (new context, refault, relaunch) and is never shared between contexts.
- **Choose delete rules deliberately.** By default, deleting a model sets the other side of its relationships to `nil` (`.nullify`). Owned children (lines of an order, steps of a recipe) need `.cascade`, or they stay orphaned in the store.
- **To-many relationships are unordered.** The order of `[OrderLine]` is not preserved across saves and fetches. Store an explicit `sortIndex` and sort on it.
- **Declare the inverse when SwiftData cannot infer it** (two relationships to the same type, for example) with `@Relationship(inverse:)`. With CloudKit, every relationship needs an inverse (see `cloudkit-sync.md`).
- **Index what you filter and sort on.** On iOS 18, `#Index<Trip>([\.startDate], [\.name, \.startDate])` speeds up fetches on those key paths.
- **Uniqueness:** `@Attribute(.unique)` on one property, or `#Unique<Trip>([\.name, \.startDate])` for a combination (iOS 18). Inserting a model whose unique values match an existing one updates the existing row (upsert) instead of failing. **Not compatible with CloudKit sync.**
- **If the app syncs with CloudKit, the rules in `cloudkit-sync.md` override this file:** every relationship optional, every non-optional attribute with a default value on its declaration, no uniqueness. Otherwise `ModelContainer` fails to load.

```swift
@Model
final class Order {
    #Unique<Order>([\.number])          // iOS 18; not with CloudKit
    #Index<Order>([\.createdAt])        // iOS 18

    var number: String
    var createdAt: Date
    @Relationship(deleteRule: .cascade, inverse: \OrderLine.order)
    var lines: [OrderLine] = []
    @Attribute(.externalStorage) var receiptImage: Data?
    @Transient var isExpanded = false

    init(number: String, createdAt: Date = .now) {
        self.number = number
        self.createdAt = createdAt
    }
}

@Model
final class OrderLine {
    var product: String
    var quantity: Int
    var sortIndex: Int                  // to-many order is not preserved
    var order: Order?

    init(product: String, quantity: Int, sortIndex: Int) {
        self.product = product
        self.quantity = quantity
        self.sortIndex = sortIndex
    }
}
```

## `@Attribute` options

| Option | Effect | Since |
| --- | --- | --- |
| `.unique` | Unique across all models of the type (upsert on conflict) | iOS 17 |
| `.externalStorage` | Large binary data stored next to the store, not inside it | iOS 17 |
| `.allowsCloudEncryption` | Stores the value encrypted in CloudKit | iOS 17 |
| `.preserveValueOnDeletion` | Keeps the value in persistent history after deletion | iOS 18 |
| `.ephemeral` | Tracks changes without persisting | iOS 17 |
| `.spotlight` | Indexes the value for Spotlight | iOS 17 |
| `.transformable(by:)` | Persists through a `ValueTransformer` | iOS 17 |
| `.codable` | Stores the encoded representation (see the whats-new skill) | iOS 27 |
| `originalName:` | Maps a renamed property to its stored name (see `migrations.md`) | iOS 17 |

## Trap: relationship arrays without a default

```swift
// ❌ Must be passed in every init, and easy to forget in migrations
var lines: [OrderLine]
```

```swift
// ✅ Empty by default (with CloudKit: `var lines: [OrderLine]? = []`)
var lines: [OrderLine] = []
```

## Trap: stored enums

Enums without raw values, and enums with associated values, are stored by case name or structure. That makes them fragile (raw-value enums encode their raw value, so renaming a case is safe as long as the raw value stays):

- **Renaming or removing a case** makes existing rows fail to decode, which crashes.
- **Adding a case** crashes older app versions that read the same data (other devices through CloudKit, extensions on an older build through an App Group).
- **Filtering on an enum inside `#Predicate`** is unreliable across OS versions.

Prefer a `String`- or `Int`-backed enum exposed through a stored raw value, and filter on the raw value:

```swift
@Model
final class TodoItem {
    var statusRaw: String = Status.open.rawValue
    var status: Status {
        get { Status(rawValue: statusRaw) ?? .open }
        set { statusRaw = newValue.rawValue }
    }
    nonisolated enum Status: String, Codable { case open, done }   // nonisolated: see concurrency.md
    init() {}
}

let open = #Predicate<TodoItem> { $0.statusRaw == "open" }
```

Treat every change to a stored struct or enum like a model change: it is part of the schema.

## Trap: property names that clash with Core Data

SwiftData models are backed by Core Data. Property names that collide with `NSManagedObject` or Objective-C members, such as `description` or `hash`, crash or misbehave at runtime. Use `summary`, `details`, `checksum` instead.

## Trap: using a deleted model

A view (or any code) that still holds a model after it was deleted and the context saved crashes when it reads a property ("backing data could no longer be found"). Hold identifiers in long-lived state, and check `model.isDeleted` or `model.modelContext == nil` before reading a model that may have been deleted elsewhere.
