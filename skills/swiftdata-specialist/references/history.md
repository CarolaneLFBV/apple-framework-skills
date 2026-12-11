# Persistent history

**SDK Version:** iOS 18, macOS 15 and later. `HistoryDescriptor.sortBy`: iOS 26, macOS 26.

Persistent history records every transaction committed to the store: inserts, updates and deletes, with the author that made them. It is how an app learns what changed while it was not looking: edits from a widget or an App Intent in another process, changes that arrived through sync, or local edits to push to a server.

## Rules

- **Name your authors.** Set `context.author` (for example `"app"`, `"widget"`, `"intent"`). Filter by author according to the job: your own author to push local edits to a server, other authors to react to external edits.
- **Advance the token over everything you fetched, not over what you kept.** Take the token from the last fetched transaction, before filtering by author. Otherwise the token lags, or becomes `nil` when every transaction was filtered out, and history is reprocessed from the start.
- **Persist the token across launches.** Tokens are `Codable`: encode the last one and store it (for example in `UserDefaults` or a file). Keep the previous token when a fetch returns nothing.
- **Keep deleted values you need.** By default a delete only records the identifier. Mark properties you need after deletion (a server ID to delete remotely, for example) with `@Attribute(.preserveValueOnDeletion)`; they appear in the tombstone.
- **Delete old history conservatively.** History grows forever. `deleteHistory(_:)` takes a `HistoryDescriptor`, not a token: delete only up to a token that **every** reader (app, extensions) has processed. With CloudKit sync enabled, the safer default is not to call `deleteHistory` at all: the mirroring relies on history and manages its own pruning.
- **Handle an expired token.** If history before your stored token was deleted, fetching after it throws `SwiftDataError.historyTokenExpired`. Catch that error specifically, do a full resynchronization, and store a fresh token.
- **One token per store.** A token belongs to one store (`storeIdentifier`). A container with several configurations needs one stored token per store.

```swift
func newTransactions(context: ModelContext, after token: DefaultHistoryToken?, excluding author: String)
    throws -> (transactions: [DefaultHistoryTransaction], lastToken: DefaultHistoryToken?) {
    var descriptor = HistoryDescriptor<DefaultHistoryTransaction>()
    if let token {
        descriptor.predicate = #Predicate { $0.token > token }
    }
    let all = try context.fetchHistory(descriptor)
    let external = all.filter { $0.author != author }
    return (external, all.last?.token ?? token)     // token covers everything fetched
}
```

```swift
var old = HistoryDescriptor<DefaultHistoryTransaction>()
old.predicate = #Predicate { $0.token < safeToken }   // processed by every reader
try context.deleteHistory(old)
```

Each transaction's `changes` lists `HistoryChange` values: `.insert`, `.update` (with the changed attributes) and `.delete` (with the tombstone).

## When not to use history

For updating SwiftUI in the same process, `@Query` already reacts to changes. Use history for cross-process work, sync side effects, and server mirroring. On iOS 27, `HistoryObserver` tells you when new transactions are available (see the whats-new skill).
