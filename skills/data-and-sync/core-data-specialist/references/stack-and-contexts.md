# Stack and contexts

**SDK Version:** iOS 10, macOS 10.12 and later (`NSPersistentContainer`). `NSPersistentStoreRemoteChangeNotificationPostOptionKey`: iOS 13, macOS 10.15. Async `perform`: iOS 15, macOS 12.

`NSPersistentContainer` owns the model, the persistent store coordinator and the stores. Its `viewContext` is a main-queue context for the UI. Background work uses private-queue contexts from `newBackgroundContext()` or `performBackgroundTask(_:)`.

## Rules

- **One container per store, created once, kept alive** for the app's lifetime (an app-level object, not a view).
- **Configure store descriptions before `loadPersistentStores`**, including the store URL. Options set afterwards are ignored.
- **Handle load errors with a recovery screen.** `loadPersistentStores` reports errors in its completion handler: migration failures, disk full, data protection. Show a recovery path and log the error. Never delete the store automatically.
- **Keep the UI on `viewContext`.** Read and edit UI-facing objects on `viewContext`, on the main thread.
- **Do heavy work in background contexts.** Imports, exports and large edits go to `newBackgroundContext()`; each context is used only inside its own `perform`.
- **Merge background saves into the UI.** Set `viewContext.automaticallyMergesChangesFromParent = true` so saves from sibling contexts on the same coordinator reach the UI.
- **Choose a merge policy on every context that saves.** The default (`NSMergePolicy.error`) makes `save()` fail on conflicts. `NSMergePolicy.mergeByPropertyObjectTrump` (the context's in-memory changes win) suits both UI contexts and import/sync contexts whose fresh data should win, including upserts with uniqueness constraints. Use `NSMergePolicy.mergeByPropertyStoreTrump` only for a writer whose changes must never overwrite what is already in the store: with constraints, it keeps the stored values and silently drops the incoming ones.
- **Use the `NSMergePolicy` class properties** (`.mergeByPropertyObjectTrump`, `.mergeByPropertyStoreTrump`, `.error`). The older `NSMergeBy…MergePolicy` globals are imported as mutable global variables and fail to compile in the Swift 6 language mode.
- **Save only when there are changes.** `if context.hasChanges { try context.save() }`, and handle the error.
- **Name contexts and set authors.** `context.name` helps debugging; `context.transactionAuthor` identifies the writer in persistent history (see `persistent-history.md`).

Setting a context's configuration properties (`name`, `mergePolicy`, `transactionAuthor`, `automaticallyMergesChangesFromParent`) right after creating it, outside `perform`, is allowed: Apple documents these setters as thread-safe. Everything that touches managed objects still goes inside `perform`.

```swift
@MainActor
final class PersistenceController {
    static let shared = PersistenceController()
    let container: NSPersistentContainer
    private(set) var loadError: (any Error)?

    init(inMemory: Bool = false, author: String = "app") {   // unique per process: "app", "widget", "intents"…
        container = NSPersistentContainer(name: "Model")
        let description = container.persistentStoreDescriptions.first!
        if inMemory {
            description.url = URL(fileURLWithPath: "/dev/null")
        }
        description.setOption(true as NSNumber, forKey: NSPersistentHistoryTrackingKey)
        description.setOption(true as NSNumber, forKey: NSPersistentStoreRemoteChangeNotificationPostOptionKey)

        var error: (any Error)?
        container.loadPersistentStores { _, loadError in                   // called once per store, synchronously by default
            if let loadError { error = loadError }                          // do not let a later success overwrite an error
        }
        loadError = error                                                     // surface a recovery UI; never delete the store

        container.viewContext.name = "viewContext"
        container.viewContext.automaticallyMergesChangesFromParent = true
        container.viewContext.mergePolicy = NSMergePolicy.mergeByPropertyObjectTrump
        container.viewContext.transactionAuthor = author
    }

    // save()-only context: never run batch requests here (its author is skipped by history processing)
    nonisolated func newEditingContext() -> NSManagedObjectContext {
        let context = container.newBackgroundContext()
        context.name = "editing"
        context.transactionAuthor = "editing"
        context.mergePolicy = NSMergePolicy.mergeByPropertyObjectTrump   // fresh server data wins
        return context
    }
}
```

`NSPersistentContainer` is `Sendable`, which is why the `nonisolated` method can use it. This sample assumes the default, synchronous store loading: the completion runs before `loadPersistentStores` returns. With `shouldAddStoreAsynchronously = true`, the completion runs off the main thread: do not capture main-actor state in it; hop back with `Task { @MainActor in … }`, and do not use the container until then.

**Authors must be unique per process.** If this controller is shared with widgets and extensions through a framework, pass each process its own author (`"app"`, `"widget"`, `"intents"`). With a shared literal, the app would skip the widget's transactions as its own (see `persistent-history.md`).

## Trap: moving or deleting store files

A SQLite store is several files: `Model.sqlite`, `Model.sqlite-wal` and `Model.sqlite-shm` (plus a hidden support folder for external binary storage). The `-wal` file holds transactions not yet written to the main file. Moving or deleting only the `.sqlite` file (typically when adopting an App Group for a widget) loses data or corrupts the store.

To relocate a store (for example into an App Group container), when a store exists at the old URL and none at the new one, before loading anything:

1. Copy it (the `type:` overloads below need iOS 15 / macOS 12; older targets use `ofType: NSSQLiteStoreType`) with `container.persistentStoreCoordinator.replacePersistentStore(at: newURL, destinationOptions: options, withPersistentStoreFrom: oldURL, sourceOptions: options, type: .sqlite)`, passing **the same options** the store is normally opened with (history tracking and remote change notifications included: a history-tracked store opened without them becomes read-only).
2. Point the store description at `newURL` and call `loadPersistentStores`.
3. Only after the new store loads and reads correctly, remove the old one with `destroyPersistentStore(at: oldURL, type: .sqlite, options: options)`.

Never use `FileManager` to move or delete store files. For a store mirrored by `NSPersistentCloudKitContainer`, relocation rebuilds the mirror: test for duplicates and full re-imports before shipping.

## Trap: `performBackgroundTask` for serial work

`performBackgroundTask(_:)` creates a new context for every call. Two calls can run concurrently and conflict on the same objects. For a sequence of related writes (an import queue), keep one background context and enqueue work with `perform` on it.

## Trap: touching `viewContext` from a background thread

`viewContext` is a main-queue context. Touching its objects from a background thread (even only to read a property) is undefined behavior: corrupted state, random crashes. Wrap access in `viewContext.perform { }` from non-main code, or hop to the main actor.

## Data protection (iOS, tvOS, visionOS, watchOS)

The default file protection for stores is `completeUntilFirstUserAuthentication`: the store is unreadable after a restart until the person unlocks the device once. Background launches before first unlock (silent pushes, background tasks, prewarming) fail to load it: handle the load error and retry later, never recreate the store.

Do not choose `FileProtectionType.complete` (`description.setOption(FileProtectionType.complete.rawValue as NSString, forKey: NSPersistentStoreFileProtectionKey)`) unless the app never touches the store in the background: with it, the store becomes unreadable every time the device locks, which breaks background tasks, silent pushes and widgets. `NSPersistentStoreFileProtectionKey` is not available on macOS.

**Shared App Group stores and suspension:** iOS terminates a suspended process that still holds a lock on an SQLite file in a shared container (crash code `0xdead10cc`). Keep saves to a shared store short, and wrap saves that may run while the app moves to the background in a background task assertion.
