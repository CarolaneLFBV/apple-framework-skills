# Persistent history

**SDK Version:** iOS 11, macOS 10.13 and later. Fetch requests for history: iOS 13.

Persistent history records every transaction written to the store, by any context, process or batch request. It is how an app catches changes made outside its own contexts: app extensions and widgets writing to a shared store, batch requests, and CloudKit mirroring.

## Enable it before loading the store

```swift
description.setOption(true as NSNumber, forKey: NSPersistentHistoryTrackingKey)
description.setOption(true as NSNumber, forKey: NSPersistentStoreRemoteChangeNotificationPostOptionKey)
```

**Never turn history tracking off once it has been on.** Opening a history-tracked store without the option makes the store read-only (and logs a warning); keep the option set in every process that opens the store, extensions included.

## Processing changes

1. Observe `.NSPersistentStoreRemoteChange`. It is posted for **every** write to the store, including the app's own, on an arbitrary queue.
2. Serialize processing: runs must not overlap. Two concurrent runs fetch from the same token and merge twice, and the last one can move the token backwards. An `actor` alone is not enough: it is reentrant at every `await`. Process synchronously inside the actor (with `performAndWait`, no suspension), or funnel notifications through a single `AsyncStream` consumer.
3. Fetch transactions after the last token you processed: `NSPersistentHistoryChangeRequest.fetchHistory(after: token)`.
4. Give each process its own author (`"app"`, `"widget"`, `"intents"`), and skip only the authors of contexts in **this** process that `automaticallyMergesChangesFromParent` already merged: a set of in-process authors whose writes are all ordinary `save()` calls. Never put the author of batch requests in that set (see `batch-operations.md`).
5. Merge the remaining changes into the UI context in one batch, with `NSManagedObjectContext.mergeChanges(fromRemoteContextSave:into:)` (or `mergeChanges(fromContextDidSave:)` with each transaction's `objectIDNotification()`, inside `viewContext.perform`).
6. Advance the token over **every** fetched transaction, including skipped ones, and store it (`NSPersistentHistoryToken` supports `NSSecureCoding`: archive it with `NSKeyedArchiver`).

```swift
actor HistoryProcessor {
    private let container: NSPersistentContainer
    private let context: NSManagedObjectContext              // one long-lived context
    private let inProcessAuthors: Set<String> = ["app", "editing"]   // this process's save()-only authors, never the batch author
    private var lastToken: NSPersistentHistoryToken?        // load from disk at startup; if none, see below

    init(container: NSPersistentContainer) {
        self.container = container
        self.context = container.newBackgroundContext()
    }

    // Synchronous on purpose: no suspension point, so the actor runs one call at a time
    func processRemoteChanges() {
        let viewContext = container.viewContext
        let token = lastToken
        let authors = inProcessAuthors
        do {
            let newToken: NSPersistentHistoryToken? = try context.performAndWait {
                let request = NSPersistentHistoryChangeRequest.fetchHistory(after: token)
                let result = try context.execute(request) as? NSPersistentHistoryResult
                let transactions = result?.result as? [NSPersistentHistoryTransaction] ?? []

                var inserted: [NSManagedObjectID] = [], updated: [NSManagedObjectID] = [], deleted: [NSManagedObjectID] = []
                for transaction in transactions where !authors.contains(transaction.author ?? "") {
                    for change in transaction.changes ?? [] {
                        switch change.changeType {
                        case .insert: inserted.append(change.changedObjectID)
                        case .update: updated.append(change.changedObjectID)
                        case .delete: deleted.append(change.changedObjectID)
                        @unknown default: break
                        }
                    }
                }
                // One merge for the whole batch, on the view context's queue
                let changes = [NSInsertedObjectsKey: inserted, NSUpdatedObjectsKey: updated, NSDeletedObjectsKey: deleted]
                viewContext.performAndWait {
                    NSManagedObjectContext.mergeChanges(fromRemoteContextSave: changes, into: [viewContext])
                }
                return transactions.last?.token ?? token     // advance over every fetched transaction
            }
            lastToken = newToken                             // persist it too
        } catch let error as NSError where error.domain == NSCocoaErrorDomain && error.code == NSPersistentHistoryTokenExpiredError {
            // History was purged: start from now and refresh what the UI shows instead of merging everything
            lastToken = container.persistentStoreCoordinator.currentPersistentHistoryToken(fromStores: nil)
        } catch {
            // log; keep the previous token
        }
    }
}
```

**Starting point.** With no stored token (first run, or after an expired token), `fetchHistory(after: nil)` returns the whole remaining history; merging all of it stalls the main thread on large stores. Initialize the token with `persistentStoreCoordinator.currentPersistentHistoryToken(fromStores: nil)` and refresh the UI instead.

`performAndWait` inside the actor blocks a thread of the cooperative pool while it waits; that is fine for short runs. For long histories, process in a single `AsyncStream` consumer instead.

## Purging

History grows forever. Delete old transactions with `NSPersistentHistoryChangeRequest.deleteHistory(before:)`, only up to a token that **every** process sharing the store has processed (track each reader's token, for example in the shared App Group defaults). With `NSPersistentCloudKitContainer`, the mirroring relies on history to export changes: purge conservatively, with a large margin.

## Expired tokens

If history before your stored token was purged, fetching after it fails with `NSPersistentHistoryTokenExpiredError`. Catch it, refetch everything the UI shows, and store a fresh token.
