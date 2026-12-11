# Concurrency

**SDK Version:** all. Async `perform(schedule:_:)`: iOS 15, macOS 12.

Every `NSManagedObjectContext` is bound to a queue: the main queue for `viewContext`, a private queue for background contexts. A context and the objects it returns may only be used on that queue.

## Rules

- **Inside `perform`, always.** Every access to a private-queue context and its objects happens inside `perform` / `performAndWait`. For `viewContext`, the main thread is enough; use `perform` from any other thread.
- **Pass `NSManagedObjectID`, never objects.** `NSManagedObjectID` is `Sendable`; `NSManagedObject` is not. Re-fetch in the destination context with `existingObject(with:)`.
- **Permanent IDs before passing them.** A newly inserted object has a temporary ID until its context saves (or `obtainPermanentIDs(for:)` runs). Other contexts cannot resolve a temporary ID.
- **Return values, not objects, from `perform`.** Map to `Sendable` structs or IDs inside the closure.
- **`existingObject(with:)` over `object(with:)`.** `object(with:)` never fails: for a deleted object it returns a fault. With the default `shouldDeleteInaccessibleFaults = true`, firing it gives an object with `isDeleted == true` and `nil`/`0` attribute values, which crashes Swift code that declared those properties non-optional. `existingObject(with:)` throws instead.

```swift
struct NoteSummary: Sendable {
    let id: NSManagedObjectID
    let title: String
}

func recentNotes(in context: NSManagedObjectContext) async throws -> [NoteSummary] {
    try await context.perform {
        let request = NSFetchRequest<Note>(entityName: "Note")
        request.sortDescriptors = [NSSortDescriptor(key: "updatedAt", ascending: false)]
        request.fetchLimit = 20
        return try context.fetch(request).map { NoteSummary(id: $0.objectID, title: $0.title ?? "") }
    }
}

func markRead(_ id: NSManagedObjectID, in context: NSManagedObjectContext) async throws {
    try await context.perform {
        guard let note = try context.existingObject(with: id) as? Note else { return }
        note.isRead = true
        if context.hasChanges { try context.save() }
    }
}
```

## Swift concurrency

- `await context.perform { … }` (iOS 15+) runs the closure on the context's queue and returns its value. The closure is `@Sendable`, which is why capturing an `NSManagedObject` in it fails to compile under strict concurrency. The `schedule` parameter defaults to `.immediate`; `.enqueued` always enqueues.
- **Do not let the closure escape its objects.** Returning an `NSManagedObject` from `perform` and using it outside is the most common Swift-concurrency bug with Core Data. Under strict concurrency the compiler flags many of these cases; it cannot flag all of them.
- **On the main actor, use `viewContext` directly**, without `perform`. Use `perform(schedule: .enqueued)` only when a block must run after work already queued on the context.
- **Default MainActor isolation (Xcode 26+ templates):** types in the module become main-actor isolated, `NSManagedObject` subclasses and the value types you build inside `perform` (like `NoteSummary`) included, which conflicts with background contexts. Mark them `nonisolated` (for example `nonisolated final class Note: NSManagedObject`, `nonisolated struct NoteSummary`), or turn the setting off for the persistence module. With "Class Definition" or "Category/Extension" codegen, Xcode generates code you cannot edit. The verified path is **Manual/None**: write the class and its `@NSManaged` properties yourself and mark the class `nonisolated`. The other option is to set the persistence module's default isolation to `nonisolated`.

## Debugging

Add the launch argument `-com.apple.CoreData.ConcurrencyDebug 1` to the scheme during development. Core Data then traps on every access from the wrong queue, which turns random crashes into a precise stack trace. Keep it on in debug builds of every developer's scheme.
