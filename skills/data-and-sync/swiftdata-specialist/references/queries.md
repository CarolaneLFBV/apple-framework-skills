# Queries and predicates

**SDK Version:** iOS 17, macOS 14 and later

`@Query` fetches in a SwiftUI view and keeps the result up to date. `FetchDescriptor` + `context.fetch` does the same imperatively. Both take a `#Predicate` and `SortDescriptor`s.

## Rules

- **Filter and sort in the query, not in Swift.** `@Query` followed by `.filter` or `.sorted` in `body` loads every row and redoes the work on each update.
- **Dynamic queries go through the view's initializer.** A `@Query` cannot read `@State`. Pass the value in and build the query in `init`.
- **Count with `fetchCount`.** Do not fetch rows to read `.count`.
- **Limit what you fetch.** `fetchLimit` and `fetchOffset` for pages, `propertiesToFetch` for wide models, `relationshipKeyPathsForPrefetching` when the UI reads a relationship of every row.

```swift
struct NoteList: View {
    @Query private var notes: [Note]

    init(searchText: String) {
        let predicate = #Predicate<Note> { note in
            searchText.isEmpty || note.title.localizedStandardContains(searchText)
        }
        _notes = Query(filter: predicate, sort: \.updatedAt, order: .reverse)
    }

    var body: some View {
        List(notes) { NoteRow(note: $0) }
    }
}
```

```swift
var descriptor = FetchDescriptor<Note>(
    predicate: #Predicate { $0.isPinned },
    sortBy: [SortDescriptor(\.updatedAt, order: .reverse)]
)
descriptor.fetchLimit = 20
let pinned = try context.fetch(descriptor)
let total = try context.fetchCount(FetchDescriptor<Note>())
```

## What `#Predicate` cannot do

`#Predicate` is translated to the store's query language. Code that compiles can still fail at runtime when the store cannot translate it.

- **No computed properties, `@Transient` properties or your own methods** inside the predicate: only stored properties.
- **Capture values, not expressions.** Compute `let cutoff = Date.now.addingTimeInterval(-86_400)` outside, then use `cutoff` inside.
- **Text search:** use `localizedStandardContains`. Case and diacritic handling in other string methods is limited.
- **Optional relationships:** use optional chaining and `??`: `$0.folder?.name == name`, `($0.folder?.name ?? "") == name`, `$0.folder == nil`. Support for `if let` and force unwraps inside `#Predicate` varies with the OS version: avoid them.
- **Properties inside stored `Codable` structs and enum values** cannot always be queried. Promote values you filter on to plain stored properties of the model (for enums, a stored raw value; see `models.md`).
- **Complex predicates (deep relationship chains, many `||`) can be slow** even when they work. Add `#Index` on the key paths (iOS 18) and measure.

## Trap: sorting on an optional relationship key path

Sorting on a key path through an optional relationship (`\.folder?.name`) is not always supported by the store. Sort on a stored property of the model itself (denormalize the value if needed).
