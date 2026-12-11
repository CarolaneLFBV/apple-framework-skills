# Records and zones

**SDK Version:** all. Async/await APIs on `CKDatabase`: iOS 15, macOS 12.

## Records

- **A record holds key-value fields** of supported types (`String`, numbers, `Date`, `Data`, `CLLocation`, `CKAsset`, `CKRecord.Reference`, and arrays of these). Field names are case-sensitive and permanent once deployed.
- **Keep records small.** A record's data (excluding assets) is limited to about 1 MB. Put large binary data in a `CKAsset`, backed by a file URL.
- **Assets are files.** Create a `CKAsset(fileURL:)` from a file you keep, unchanged, until the save completes. On fetch, copy the asset's `fileURL` to your own storage: CloudKit may delete its cache.
- **References** (`CKRecord.Reference`) link records **in the same zone**. `action: .deleteSelf` cascades deletion from the target (CloudKit limits how many records can point at one target with `.deleteSelf`; keep fan-out small). Use `record.parent` (not a field) to build share hierarchies (see `sharing.md`).
- **Requests have size limits.** Apple's `limitExceeded` documentation gives 400 items (records or shares) and 2 MB (excluding assets) per request, while the CKSyncEngine page states 250 records per request, and the server can change them. Do not treat 400 as safe: keep raw batches well below that (for example 200–250 records) and split in half on `limitExceeded`. `CKSyncEngine` batches are capped for you.
- **Keep system fields.** After a successful save or fetch, store the record's system fields alongside your local data, and recreate the record from them when you send an update. That preserves the change tag the server uses to detect conflicts.

```swift
extension CKRecord {
    var archivedSystemFields: Data {
        let coder = NSKeyedArchiver(requiringSecureCoding: true)
        encodeSystemFields(with: coder)
        return coder.encodedData
    }

    convenience init?(archivedSystemFields data: Data) {
        guard let coder = try? NSKeyedUnarchiver(forReadingFrom: data) else { return nil }
        coder.requiresSecureCoding = true
        self.init(coder: coder)
        coder.finishDecoding()
    }
}

let id = CKRecord.ID(recordName: note.uuid.uuidString, zoneID: notesZoneID)
let record = note.systemFields.flatMap(CKRecord.init(archivedSystemFields:))
    ?? CKRecord(recordType: "Note", recordID: id)
record["title"] = note.title as CKRecordValue
record.encryptedValues["body"] = note.body as CKRecordValue

let (saveResults, _) = try await database.modifyRecords(
    saving: [record], deleting: [], savePolicy: .ifServerRecordUnchanged, atomically: false)
for (recordID, result) in saveResults {
    switch result {
    case .success(let saved):
        store.saveSystemFields(saved.archivedSystemFields, for: recordID)
    case .failure(let error):
        handle(error, for: recordID)      // see errors-and-conflicts.md
    }
}
```

**`atomically` defaults to `true`.** In a custom zone, an atomic call throws `partialFailure` as soon as one record fails (inspect `partialErrorsByItemID`; the other records fail with `batchRequestFailed`). With `atomically: false`, as above, the call throws only for request-level failures, and **per-record errors, including `serverRecordChanged`, are in the returned results**: always iterate them. Use atomic saves only when records must land together in a custom zone, and handle the thrown `partialFailure`; pass `atomically: false` explicitly everywhere else (default zone, public database).

## Record names

Use stable, client-generated record names (a UUID you also store locally). Server-generated names make it impossible to match a record to local data after a failure.

## Zones

| | Default zone | Custom zone |
| --- | --- | --- |
| Available in | Private and public databases | Private database (and shared, as seen by participants) |
| Fetch changes with a token | No | Yes (`recordZoneChanges(inZoneWith:since:)`) |
| Atomic multi-record saves | No | Yes |
| Sharing a whole zone | No | Yes |

**Sync private data in custom zones.** The default zone cannot report what changed since a token. Create the zone once (`CKRecordZone(zoneName:)` saved with `modifyRecordZones`) before saving records into it, and handle `zoneNotFound` as described in `errors-and-conflicts.md`.

## Change tokens

`databaseChanges(since:)` and `recordZoneChanges(inZoneWith:since:)` return one page of changes, a new token and `moreComing`.

- **Loop while `moreComing` is true**, passing the latest token each time. Stopping after the first page silently misses changes.
- **Persist the token after applying each page locally**, so a crash replays changes instead of skipping them. With `CKFetchRecordZoneChangesOperation`, tokens also arrive mid-fetch through `recordZoneChangeTokensUpdatedBlock`.
- **Database changes include deleted and purged zones.** Delete the local data of those zones; do not recreate them (see `errors-and-conflicts.md`). **Except zones deleted by an encrypted-data reset: re-upload those** (see `accounts-and-privacy.md`, including the iOS 15–16 case).
- A `changeTokenExpired` error means refetching from `nil`. That refetch returns only existing records: then delete local non-dirty rows of the zone it did not return.

## Queries

`CKQuery` works on the public database and on the private and shared databases. On the private database, a query without a zone ID searches only the default zone: pass the custom zone's ID. The shared database has no default zone, so a query there must always specify the zone ID. Every field used in a predicate or sort needs an index in the schema (**Queryable** for predicates, **Sortable** for sorting, **Searchable** for `self CONTAINS` tokenized search). Queries without a predicate on a field (`NSPredicate(value: true)`) need `recordName` marked Queryable. Indexes are part of the schema: add them in development and deploy them to production (see `setup-and-environments.md`).

**Query results are paged.** `records(matching:inZoneWith:desiredKeys:resultsLimit:)` returns `(matchResults, queryCursor)`. Loop with `records(continuingMatchFrom:)` while `queryCursor` is non-nil; ignoring it silently returns only the first page.

**Shares in system fields.** Decode archived system fields of a `CKShare` with `CKShare(coder:)`, not `CKRecord(coder:)`.
