# Fetching

**SDK Version:** all. `@FetchRequest`: iOS 13. `@SectionedFetchRequest`: iOS 15.

## Rules

- **Build predicates with format arguments, never string interpolation.** `NSPredicate(format: "%K == %@", #keyPath(Note.folder), folder)`. Interpolated strings break on quotes and are an injection risk.
- **Use `%K` for key paths and `%@` for objects.** Pass numbers as `NSNumber` with `%@` (or `%ld` for a 64-bit `Int`; `%d` is 32-bit). Pass `Date` and `UUID` as `as NSDate` / `as NSUUID`. A Swift value whose type does not match its specifier is a classic crash.
- **Text search:** `CONTAINS[cd]` for case- and diacritic-insensitive matching; it cannot use an index, so it is slow on large tables. For large datasets, store a normalized search key (lowercased, diacritics removed) and use `BEGINSWITH` without `[cd]`, on an indexed attribute: the modifiers prevent index use.
- **Set `fetchBatchSize`** for lists (around 2–3 screens of rows). Without it, fetching a large table loads every row.
- **Prefetch relationships the UI reads** with `relationshipKeyPathsForPrefetching`, or each row fires a separate fault (the N+1 problem).
- **Count with `count(for:)`**, not by fetching and reading `.count`.
- **Fetch only what you need.** For aggregates or exports, use `resultType = .dictionaryResultType` with `propertiesToFetch`, or `NSExpression` aggregates; these return plain dictionaries without managed objects.
- **Sort deterministically.** Add a unique secondary sort (creation date, identifier) so equal keys do not reorder between fetches.

```swift
let request = NSFetchRequest<Note>(entityName: "Note")
request.predicate = NSPredicate(format: "%K == %@ AND %K == NO", #keyPath(Note.folder), folder, #keyPath(Note.isArchived))
request.sortDescriptors = [
    NSSortDescriptor(keyPath: \Note.updatedAt, ascending: false),
    NSSortDescriptor(keyPath: \Note.createdAt, ascending: false),
]
request.fetchBatchSize = 40
request.relationshipKeyPathsForPrefetching = ["tags"]
```

## Faults

A fetched object is often a fault: its data loads when a property is first read. If the object was deleted in another context, the default (`shouldDeleteInaccessibleFaults = true`) turns the fault into an object with `isDeleted == true` and `nil`/`0` values; Swift properties declared non-optional (or force-unwrapped) then crash. Only with `shouldDeleteInaccessibleFaults = false` does firing throw an exception ("CoreData could not fulfill a fault"). Merging changes (`automaticallyMergesChangesFromParent`) and history processing (see `persistent-history.md`) keep contexts current; code that holds objects for a long time should check `isDeleted` or re-fetch by ID.

## NSFetchedResultsController

- Requires at least one sort descriptor; the first sort key must match `sectionNameKeyPath` ordering when sectioning.
- Use a `cacheName` only with a fixed request; changing the predicate requires `deleteCache(withName:)`.
- With diffable data sources, implement `controller(_:didChangeContentWith:)` and apply the snapshot. Objects changed in place need reconfiguring explicitly, because their IDs did not change.

## SwiftUI

- `@FetchRequest(sortDescriptors:predicate:animation:)` and `@SectionedFetchRequest` read from the environment's `managedObjectContext`: inject `viewContext` with `.environment(\.managedObjectContext, …)`.
- To change a filter at runtime (iOS 15+), set `notes.nsPredicate` (or `notes.sortDescriptors`) on the `FetchedResults` value, for `@FetchRequest var notes`; do not rebuild the view with a new `@FetchRequest`.
- `@ObservedObject` an `NSManagedObject` in row views so edits refresh the row.
