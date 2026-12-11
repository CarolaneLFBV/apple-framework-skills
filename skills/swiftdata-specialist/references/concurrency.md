# Concurrency

**SDK Version:** iOS 17, macOS 14 and later

A `ModelContext` and the models it returns belong to one actor. The container's `mainContext` belongs to the main actor. Model instances are not `Sendable`.

## Rules

- **Never send a model instance to another actor.** Send its `persistentModelID` (a `PersistentIdentifier`, which is `Sendable`), and look the model up again in the destination context.
- **One context per actor.** Background work gets its own context, created on the actor that uses it. Never use `mainContext` from a background task.
- **Use `@ModelActor` for background work.** The macro gives the actor a `modelContainer`, a `modelContext` that runs on the actor, and a subscript that resolves identifiers: `self[id, as: Note.self]`.
- **Save before handing identifiers out.** The `persistentModelID` of a newly inserted model is temporary until its context saves; other contexts cannot resolve a temporary identifier.
- **Save in the background context before the main context needs the data.** The main context sees background changes after the background context saves (iOS 18+; on iOS 17, `@Query` may not refresh after a save from a `@ModelActor`: force a refetch, for example by changing the view's `id`).
- **Resolve identifiers safely.** Use `self[id, as: T.self]` in a `@ModelActor` (it returns `nil` when nothing is found), or fetch with `#Predicate { $0.persistentModelID == id }`. `context.model(for:)` never returns `nil`: for a deleted or never-saved row it returns a model without backing data, and reading a property crashes.
- **Return values, not models.** A background actor returns identifiers or plain `Sendable` structs. Inputs passed in (payloads) must be `Sendable` too.

```swift
struct NotePayload: Sendable {
    let title: String
    let body: String
}

@ModelActor
actor NoteImporter {
    func importNotes(_ payloads: [NotePayload]) throws -> [PersistentIdentifier] {
        let notes = payloads.map { Note(title: $0.title, body: $0.body) }
        notes.forEach { modelContext.insert($0) }
        try modelContext.save()                       // identifiers become permanent here
        return notes.map(\.persistentModelID)
    }

    func markRead(_ id: PersistentIdentifier) throws {
        guard let note = self[id, as: Note.self] else { return }
        note.isRead = true
        try modelContext.save()
    }
}
```

## Default actor isolation (Xcode 26+ projects)

New projects created with Xcode 26 or later set **Default Actor Isolation** to `MainActor`. Every type without an explicit isolation, `@Model` classes included, then becomes main-actor isolated, and using those models inside a `@ModelActor` produces isolation errors. Mark models `nonisolated`, as Apple's engineers recommend ([forum thread](https://developer.apple.com/forums/thread/788262)):

```swift
@Model
nonisolated final class Note {
    var title: String
    var body: String
    var isRead = false
    init(title: String, body: String) { self.title = title; self.body = body }
}
```

Also mark the `Codable` structs and enums stored in models `nonisolated`, including types nested in the model: under `MainActor` default isolation their `Codable` conformances are main-actor isolated too, and using them from a `@ModelActor` produces isolation errors.

Check the build setting before deciding: projects created before Xcode 26 default to `nonisolated` and need nothing.

## Where a `@ModelActor` runs

A `@ModelActor` created from the main actor has been observed to run its context's work on the main thread on iOS 17 and 18. When the work must leave the main thread (large imports), create the actor from a detached task and measure with Instruments.

```swift
let importer = await Task.detached { NoteImporter(modelContainer: container) }.value
let ids = try await importer.importNotes(payloads)
```

## Trap: passing the model

```swift
// ❌ Compile error under strict concurrency, data race without it
Task.detached {
    note.isRead = true
}
```

```swift
// ✅ Pass the identifier to the actor that owns a context
let id = note.persistentModelID
Task {
    try await importer.markRead(id)
}
```
