# Model inheritance

**SDK Version:** iOS 26, macOS 26 and later

Model inheritance requires a **deployment target of iOS/macOS 26**. Do not gate subclasses with `@available` in an app that still runs on older systems: the store's schema would differ between OS versions, with no versioned schema describing the change.

A `@Model` class can subclass another `@Model` class. A query on the base class returns instances of every subclass (a deep query).

## When it fits

- A true "is a" hierarchy: `BusinessTrip` and `PersonalTrip` are both a `Trip`.
- You need queries across all kinds (all trips) **and** queries on one kind.

## When it does not

- Subclasses would only share a few common properties: use a protocol instead.
- You only ever query one kind at a time: separate models are simpler.
- The difference is a flag or a small set of variants: use a `Bool`, or a raw-value enum stored through its raw value plus optional properties for the variant-specific data (see `models.md`). Enums with associated values have been fragile as stored properties.

## Rules

- **Mark every subclass `@Model`** and inherit from the base model class.
- **List every subclass in the schema**: in `.modelContainer(for: [Trip.self, BusinessTrip.self, PersonalTrip.self])` and in `VersionedSchema.models`. Subclasses are not discovered through relationships.
- **Keep the hierarchy shallow.** One level of subclasses covers most needs; deep chains make queries and migrations harder.
- **Filter by kind with `is` in the predicate**, not with a duplicated type flag.
- **Changing the hierarchy is a migration.** Moving a property between base and subclass, or adding a subclass to shipped data: declare it in a versioned schema (see `migrations.md`) and test the update path from the previous build.

```swift
@Model class Trip {
    var name: String
    var startDate: Date
    init(name: String, startDate: Date) { self.name = name; self.startDate = startDate }
}

@Model final class BusinessTrip: Trip {           // deployment target iOS/macOS 26
    var expenseCode: String
    init(name: String, startDate: Date, expenseCode: String) {
        self.expenseCode = expenseCode
        super.init(name: name, startDate: startDate)
    }
}

let businessOnly = #Predicate<Trip> { $0 is BusinessTrip }
```

Combine a kind predicate with another predicate with `evaluate` (calling `evaluate` inside `#Predicate` needs iOS 17.4): `#Predicate<Trip> { kind.evaluate($0) && search.evaluate($0) }`.
