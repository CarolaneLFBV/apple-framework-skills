# Container and context

**SDK Version:** iOS 17, macOS 14 and later

A `ModelContainer` owns the schema and the stores. A `ModelContext` tracks inserted and changed models and saves them. The container's `mainContext` is bound to the main actor and is the one SwiftUI injects.

## Rules

- **One container per store, created once.** In SwiftUI, apply `.modelContainer(...)` at the top of the hierarchy (on the `WindowGroup` content or the scene). Creating containers in views or per request creates competing stacks.
- **List every model type explicitly.** SwiftData can discover models reachable through relationships, but subclasses (iOS 26) are not reachable that way, and explicit lists avoid surprises. In a `VersionedSchema`, list every model too.
- **The main context autosaves periodically** (`autosaveEnabled`). Contexts you create yourself do not, unless you set `autosaveEnabled = true`.
- **Save explicitly when it matters.** Call `try context.save()` before work that reads the store from elsewhere (a widget reload, a background actor, sharing), before tests assert on stored data, and after imports. Periodic autosave gives no timing guarantee.
- **`insert` before relying on persistence.** A model that was never inserted (or attached to an inserted model through a relationship) is never saved.
- **Handle container errors with a recovery path.** `ModelContainer(for:)` throws (schema mismatch, failed migration, unreadable store). Show a screen that explains the problem and offers support or export. **Never delete or recreate the store automatically**: that destroys the person's data.

```swift
@main
struct NotesApp: App {
    private let result: Result<ModelContainer, any Error>

    init() {
        result = Result { try ModelContainer(for: Note.self, Folder.self) }
    }

    var body: some Scene {
        WindowGroup {
            switch result {
            case .success(let container):
                ContentView().modelContainer(container)
            case .failure(let error):
                StoreErrorView(error: error)          // Explain, offer support; never wipe the store
            }
        }
    }
}
```

## `ModelConfiguration`

- `isStoredInMemoryOnly: true`: previews and tests.
- `allowsSave: false`: read-only store.
- `groupContainer:`: where the store lives relative to App Groups (see the trap below).
- `cloudKitDatabase:`: choose or disable the CloudKit container (see `cloudkit-sync.md`).

## Trap: adding an App Group to a shipped app

`groupContainer` defaults to `.automatic`, which uses the app's **primary App Group container** as the store location when the app has one. A shipped app without App Groups stores its data in its own container. The day you add an App Groups entitlement (typically for a first widget), the default store moves to a new, empty location: every person sees their data disappear.

Before adding the entitlement to a shipped app, choose one:

- Keep the existing store where it is with `ModelConfiguration(groupContainer: .none)`, and share data with the extension another way; or
- Move the store once, before creating the container: copy the store file, its `-wal` and `-shm` files, **and the `.<storename>_SUPPORT` folder next to it** (it holds `.externalStorage` data) into the group container. `NSPersistentStoreCoordinator.replacePersistentStore(at:…)` is a safer copy mechanism for the store itself, since it handles the WAL. Open the new store with an explicit `ModelConfiguration(url:)`, and delete the old files only after the app has read data back from the new store.

Two more traps when moving:

- **Extensions can create an empty store first.** Once the App Group exists, a widget using the default configuration can create an empty store in the group container before the app runs its move. Make extensions open the store only after a "migrated" flag in the shared `UserDefaults(suiteName:)` is set (or give them the same explicit URL), and treat an existing but empty destination as replaceable (`replacePersistentStore` overwrites it).
- **CloudKit apps re-mirror.** A store at a new location rebuilds its CloudKit mirror. Test for duplicates or a full re-import before shipping.

Test the update path from the App Store build, not a fresh install.

## Sharing the store with extensions

Widgets, App Intents extensions and Share extensions need the same App Group and a configuration pointing to it. Each process has its own container and context. A change saved in one process **may not** be reflected in the other until it fetches again: save in the writer, then make the reader reload explicitly (for widgets, `WidgetCenter.shared.reloadTimelines(ofKind:)`). On iOS 27, `ResultsObserver` and `HistoryObserver` react to changes from other processes (see the whats-new skill).

## Trap: deleting and saving in a loop

```swift
// ❌ One save per iteration: slow, and each save triggers UI updates
for note in oldNotes {
    context.delete(note)
    try context.save()
}
```

```swift
// ✅ Batch delete with a predicate, then save once
try context.delete(model: Note.self, where: #Predicate { $0.isArchived })
try context.save()
```

`delete(model:where:includeSubclasses:)` removes the matching models from the store **at the next `save()`**: always save after it. A relationship constraint violation (a non-optional inverse, a `.deny` rule) can surface from the `delete` call or from `save()`: handle both, and fall back to deleting in a loop with a single save. `includeSubclasses` defaults to `true`, which matters with inheritance. Models already loaded in memory may show stale state until they are fetched again.
