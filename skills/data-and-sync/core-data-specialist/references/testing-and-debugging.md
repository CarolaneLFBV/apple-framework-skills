# Testing and debugging

**SDK Version:** all

## Tests

- **A fresh store per test.** Use an SQLite store at `/dev/null` (`description.url = URL(fileURLWithPath: "/dev/null")`): it behaves like SQLite (constraints, batch requests) and starts empty. `NSInMemoryStoreType` does not support batch requests or some SQLite behaviors.
- **Load the model once.** Creating several containers that each load `Model.momd` makes Core Data warn "Multiple NSEntityDescriptions claim the NSManagedObject subclass", and entity lookups become ambiguous. Load the `NSManagedObjectModel` once (a static) and pass it to every container: `NSPersistentContainer(name: "Model", managedObjectModel: sharedModel)`.
- **Use `perform` in tests too.** Tests on background contexts must use `perform`; tests on `viewContext` run on the main actor.
- **No CloudKit in tests.** Use `NSPersistentContainer`, or clear `cloudKitContainerOptions` on test store descriptions.
- **Test migrations with real stores:** keep a store file created by each shipped version as a test fixture, copy it to a temporary directory, and open it with the current model.

```swift
enum TestModel {
    // NSManagedObjectModel is not Sendable; it is immutable once loaded and shared read-only.
    nonisolated(unsafe) static let model: NSManagedObjectModel = {
        // Bundle.main is the test runner in non-hosted tests: use the app's or package's bundle
        let bundle = Bundle(for: PersistenceMarker.self)          // Bundle.module in a Swift package
        let url = bundle.url(forResource: "Model", withExtension: "momd")!
        return NSManagedObjectModel(contentsOf: url)!
    }()
}

// PersistenceMarker: any class declared in the APP or FRAMEWORK target that contains the model
// (reached through @testable import). Declared in the test target, Bundle(for:) returns the
// .xctest bundle, the .momd is not found, and the force-unwrap crashes.

func makeTestContainer() throws -> NSPersistentContainer {
    let container = NSPersistentContainer(name: "Model", managedObjectModel: TestModel.model)
    container.persistentStoreDescriptions.first!.url = URL(fileURLWithPath: "/dev/null")
    var loadError: (any Error)?
    container.loadPersistentStores { _, error in if let error { loadError = error } }
    if let loadError { throw loadError }
    return container
}
```

## Launch arguments

Add them to the scheme (Run › Arguments) during development:

| Argument | Effect |
| --- | --- |
| `-com.apple.CoreData.ConcurrencyDebug 1` | Traps on any access from the wrong queue |
| `-com.apple.CoreData.SQLDebug 1` | Logs SQL statements (levels 1 to 4 for more detail) |
| `-com.apple.CoreData.MigrationDebug 1` | Logs migration steps |
| `-com.apple.CoreData.CloudKitDebug 1` | Logs CloudKit mirroring activity |
| `-com.apple.CoreData.Logging.stderr 1` | Sends Core Data logs to the Xcode console (otherwise the debug output above may not appear) |

## Instruments

The **Core Data** template shows fetches, saves and faults with their durations. Look for many small fetches (missing prefetching) and fault storms in scrolling lists.
