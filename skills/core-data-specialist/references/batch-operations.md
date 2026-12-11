# Batch operations

**SDK Version:** `NSBatchUpdateRequest`: iOS 8. `NSBatchDeleteRequest`: iOS 9. `NSBatchInsertRequest`: iOS 13. Block-based batch insert initializers: iOS 14.

Batch requests run in the persistent store (SQLite only), without loading objects into a context. They are fast and memory-light, and they **bypass every context**: no validation, no change notifications to live contexts, no in-memory objects updated.

## Rules

- **SQLite stores only.** Batch requests are not supported by `NSInMemoryStoreType`; tests that use them need an SQLite store (at `/dev/null` or in a temporary directory).
- **Merge the result into live contexts.** Ask for object IDs and merge them with `NSManagedObjectContext.mergeChanges(fromRemoteContextSave:into:)`. Otherwise the UI keeps showing deleted or stale objects. The result type names differ per request: `NSBatchDeleteRequest.resultType = .resultTypeObjectIDs`, `NSBatchInsertRequest.resultType = .objectIDs`, `NSBatchUpdateRequest.resultType = .updatedObjectIDsResultType`.
- **Or rely on persistent history.** With history tracking enabled, batch changes appear as transactions that you merge like any other external change (see `persistent-history.md`). Choose one mechanism, not both. If you rely on history, run batch requests on a context whose `transactionAuthor` (for example `"batch"`) is **not** in the history processor's skip list: `automaticallyMergesChangesFromParent` never sees batch requests, so skipping their author means the UI never receives them. The samples below merge directly from result IDs and run on contexts without an author: **if the app runs a history processor, drop their direct `mergeChanges` calls**, or the changes are merged twice.
- **Batch requests cannot set relationships.** `NSBatchInsertRequest` and `NSBatchUpdateRequest` only write attributes. Store foreign keys as attributes, or link relationships in a follow-up pass in a regular context.
- **Batch delete and relationships.** A `.deny` delete rule makes a batch delete fail; mandatory relationships it would break make it fail too. Test cascade and nullify behavior with real data before relying on it.
- **Uniqueness constraints and batch insert:** with a merge policy on the executing context (`NSMergePolicy.mergeByPropertyObjectTrump`), duplicates update existing rows instead of failing.
- **Batch insert in chunks.** Use the block-based initializer (`dictionaryHandler:` or `managedObjectHandler:`) to stream rows instead of building one huge array.
- **Refer to entities by name.** `NSBatchInsertRequest(entityName:dictionaryHandler:)` avoids `Note.entity()`, which resolves through the class and becomes ambiguous when several models or containers are loaded (tests).

```swift
func deleteArchived(container: NSPersistentContainer) async throws {
    let context = container.newBackgroundContext()
    let ids: [NSManagedObjectID] = try await context.perform {
        let fetch = NSFetchRequest<NSFetchRequestResult>(entityName: "Note")
        fetch.predicate = NSPredicate(format: "isArchived == YES")
        let delete = NSBatchDeleteRequest(fetchRequest: fetch)
        delete.resultType = .resultTypeObjectIDs
        let result = try context.execute(delete) as? NSBatchDeleteResult
        return result?.result as? [NSManagedObjectID] ?? []
    }
    await container.viewContext.perform {
        NSManagedObjectContext.mergeChanges(
            fromRemoteContextSave: [NSDeletedObjectsKey: ids],
            into: [container.viewContext]
        )
    }
}
```

```swift
struct NoteRow: Sendable {
    let id: String
    let title: String
}

func importNotes(_ rows: [NoteRow], container: NSPersistentContainer) async throws {
    let context = container.newBackgroundContext()
    context.mergePolicy = NSMergePolicy.mergeByPropertyObjectTrump   // upsert on the "identifier" constraint
    let ids: [NSManagedObjectID] = try await context.perform {
        var index = 0
        let insert = NSBatchInsertRequest(entityName: "Note", dictionaryHandler: { dictionary in
            guard index < rows.count else { return true }      // true = finished
            dictionary["identifier"] = rows[index].id
            dictionary["title"] = rows[index].title
            index += 1
            return false
        })
        insert.resultType = .objectIDs
        let result = try context.execute(insert) as? NSBatchInsertResult
        return result?.result as? [NSManagedObjectID] ?? []
    }
    await container.viewContext.perform {
        NSManagedObjectContext.mergeChanges(
            fromRemoteContextSave: [NSInsertedObjectsKey: ids, NSUpdatedObjectsKey: ids],   // upserts: some IDs are updated rows
            into: [container.viewContext]
        )
    }
}
```
