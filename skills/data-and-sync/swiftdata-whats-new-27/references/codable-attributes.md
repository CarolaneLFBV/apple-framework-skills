# Codable attributes

**SDK Version:** iOS, iPadOS, macOS, tvOS, visionOS, watchOS 27.0 and later

`@Attribute(.codable)` is part of the schema, and the schema cannot differ between OS versions. It requires a **deployment target of iOS/macOS 27**. It cannot be gated with `#available` or `@available`.

By default, SwiftData infers a schema from the properties of stored value types. That fails for types that contain classes, such as framework identifiers you do not own, and crashes with "Class property within Persisted Struct/Enum is not supported".

`@Attribute(.codable)` (`Schema.Attribute.Option.codable`) tells SwiftData to store the property's **encoded representation** instead of inferring a schema from it.

```swift
import SwiftData
import MapKit

@Model
final class Place {
    var name: String
    @Attribute(.codable) var mapItemIdentifier: MKMapItem.Identifier?

    init(name: String, mapItemIdentifier: MKMapItem.Identifier?) {
        self.name = name
        self.mapItemIdentifier = mapItemIdentifier
    }
}
```

## What it costs

- **Opaque to queries.** The value cannot be used in a `#Predicate` or a `SortDescriptor`.
- **No migration.** Changing the type's shape (adding or removing properties) does not trigger a schema migration. The type's `Codable` implementation must decode both older and newer encodings.

## Rules

- **An escape hatch for types you do not own.** For your own types, use a `@Model` or a plain `Codable` value type made of supported properties: they stay queryable, sortable and migratable.
- **Promote what you filter on.** If you need to filter by part of the value, also store that part in a normal property.
- **Version the encoding** of types whose shape you control (a version field, or `decodeIfPresent` for new keys), since SwiftData will not migrate them.
- **Treat switching an existing property to `.codable` as a migration.** Its stored representation changes; test the update from the previous build. Behavior with CloudKit sync and with `#Index` is not documented: verify before relying on it.
