# Sectioned queries

**SDK Version:** iOS, iPadOS, macOS, tvOS, visionOS, watchOS 27.0 and later

If the deployment target is below 27, a property cannot be marked unavailable: put the sectioned `@Query` in its own view type marked `@available(iOS 27, macOS 27, *)`, pick it with `if #available` in the parent, and give older systems a view with a plain `@Query` that groups in Swift (`Dictionary(grouping:by:)`).

`@Query` takes a `sectionBy:` key path. The key path starts at the model and leads to a `String` (or `String?`). Results are grouped by that value.

## Two ways to read sections

**1. Declare the property as `SectionedResults` (preferred).** The property itself is the list of sections.

```swift
@available(iOS 27, macOS 27, *)
struct TripSections: View {
    @Query(sort: \Trip.startDate, sectionBy: \.destination)
    private var trips: SectionedResults<Trip, String>

    var body: some View {
        List {
            ForEach(trips) { section in
                Section(section.title.isEmpty ? "No destination" : section.title) {
                    ForEach(section) { trip in
                        TripRow(trip: trip)
                    }
                }
            }
        }
    }
}
```

**2. Keep `[Trip]` and read sections through the `_trips` backing storage** that the `@Query` macro generates. Useful when the view also needs the flat array.

```swift
// Inside a view marked @available(iOS 27, macOS 27, *)
@Query(sort: \Trip.startDate, sectionBy: \.destination)
private var trips: [Trip]

var body: some View {
    List {
        ForEach(_trips.sections) { section in
            Section(section.id) {
                ForEach(section) { trip in       // the section's trips, not `trips`
                    TripRow(trip: trip)
                }
            }
        }
    }
}
```

`sections` is empty when the query has no `sectionBy:`.

## `ResultsSection`

Each section is a `RandomAccessCollection` of models. `title` (also `id`) is the shared value of the `sectionBy` key path, as a `String`.

## Rules

- **Sort by the section key first** if you want sections in a predictable order (alphabetical by key), then by the in-section order. How sections are ordered otherwise is not documented.
- **`nil` keys land in the `""` section.** With a `String?` key path, models whose key is `nil` are grouped under an empty title: give it a display label.
- **Use a stored `String` property as the key.** For a date or an enum, store a derived `String` (a month key such as `"2026-12"`, an enum raw value) and section on it.
- **The inner `ForEach` iterates the section.** Iterating the whole array inside each section repeats every row in every section.

## Trap: type mismatch after adding `sectionBy:`

Developers report ([forum thread](https://developer.apple.com/forums/thread/850344)) that building a sectioned `Query` in `init` while the property is declared `[Trip]` fails with an error of the form "'init(filter:sort:transaction:sectionBy:)' requires the types '[Trip]' and 'SectionedResults<…, String>' be equivalent".

```swift
// ❌ Property type does not match the sectioned initializer
@Query private var trips: [Trip]
init(filter: Predicate<Trip>) {
    _trips = Query(filter: filter, sort: [SortDescriptor(\.startDate)], sectionBy: \.destination)
}
```

The reported fix is to declare the property with the sectioned type. Verify it compiles in your project; the documented macro form `@Query(sort:sectionBy:) var trips: SectionedResults<Trip, String>` is the safe fallback.

```swift
// ✅ Declare the type the sectioned initializer produces
@Query private var trips: SectionedResults<Trip, String>
init(filter: Predicate<Trip>) {
    _trips = Query(filter: filter, sort: [SortDescriptor(\.startDate)], sectionBy: \.destination)
}
```
