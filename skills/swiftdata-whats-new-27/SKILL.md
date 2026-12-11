---
name: swiftdata-whats-new-27
description: "New SwiftData APIs in iOS/iPadOS/macOS/watchOS/tvOS/visionOS 27. Consult when adopting or asked about: sectioned fetches with @Query(sort:sectionBy:) or Query(_:animation:sectionBy:), the _query.sections accessor, SectionedResults and ResultsSection; the error \"requires the types '[T]' and 'SectionedResults<T, String>' be equivalent\"; @Attribute(.codable) / Schema.Attribute.Option.codable for Codable types you don't own (and the crash 'Class property within Persisted Struct/Enum is not supported' on iOS 27); ResultsObserver for live fetch results outside SwiftUI; HistoryObserver and eventCounter; withContinuousObservation with these observers; 'what's new in SwiftData in iOS 27'. Also load the swiftdata-specialist skill for version-independent SwiftData practices (models, containers, queries, concurrency, migrations, CloudKit, history)."
---

This guidance is grounded in Apple's SwiftData documentation for SDK 27. Prefer it over recalled patterns: these APIs are newer than most training data. Do not invent APIs or parameters that are not documented in the references below.

Before writing or modifying code that uses an SDK 27 SwiftData API, read the matching reference. Check the deployment target first; the APIs do not gate the same way:

- **`@Attribute(.codable)`** changes the schema: it requires a deployment target of iOS/macOS 27. It cannot be gated per OS version.
- **A sectioned `@Query`** lives in its own view type marked `@available(iOS 27, macOS 27, *)`, chosen with `if #available` in the parent; the fallback view uses a plain `@Query` and groups in Swift.
- **`ResultsObserver`, `HistoryObserver` and `withContinuousObservation`**: the class that owns them is marked `@available(iOS 27, macOS 27, *)`, with an older code path for earlier systems.

For any compile error mentioning `SectionedResults` after adding `sectionBy:`, consult `references/sectioned-queries.md` before changing the code: the fix is the property's declared type, not the query.

# References

- `references/sectioned-queries.md`: Use when grouping query results into sections. Covers `sectionBy:` on `@Query`, the two ways to read sections, `SectionedResults` and `ResultsSection`.
- `references/codable-attributes.md`: Use when storing a `Codable` type you do not own, or after the "Class property within Persisted Struct/Enum" crash. Covers `@Attribute(.codable)`, what it costs (no predicates, no sorting, no migration), and when not to use it.
- `references/observers.md`: Use when code outside a SwiftUI view must react to data changes, or when the app processes changes from other processes or sync. Covers `ResultsObserver`, `HistoryObserver`, and observing them with `withContinuousObservation`.
