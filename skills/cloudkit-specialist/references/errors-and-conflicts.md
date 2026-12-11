# Errors and conflicts

**SDK Version:** all. `CKError.retryAfterSeconds`: iOS 8.

Every CloudKit call can fail. Most failures are normal states (no network, no account, throttling) and must be handled without bothering the person.

## Retry later (transient)

| Code | Action |
| --- | --- |
| `networkUnavailable`, `networkFailure` | Retry when connectivity returns |
| `serviceUnavailable`, `requestRateLimited`, `zoneBusy` | Retry after `error.retryAfterSeconds` (fall back to exponential backoff when it is `nil`) |
| `notAuthenticated`, `accountTemporarilyUnavailable` | Wait for an account change (see `accounts-and-privacy.md`) |
| `serverResponseLost` | The request may have succeeded. Retry, and expect `serverRecordChanged` against your own write: resolve it like any conflict |

**Always honor `retryAfterSeconds`.** Retrying sooner extends the throttling. `CKSyncEngine` handles these codes except `serverResponseLost` (see `sync-engine.md`); raw operations must handle all of them.

## Needs app logic

| Code | Meaning | Action |
| --- | --- | --- |
| `partialFailure` | Some items in a batch failed | Inspect `error.partialErrorsByItemID` (keys are `CKRecord.ID` / `CKRecordZone.ID`) and handle each item's error |
| `serverRecordChanged` | The server has a newer version of the record | Resolve the conflict (below) |
| `zoneNotFound` | The zone does not exist | Private database: fetch database changes first. Recreate the zone (clearing the stored system fields of its records) only if this device never saw it on the server, or if it was deleted by an encrypted-data reset; never if it was deleted or purged. If `userInfo[CKErrorUserDidResetEncryptedDataKey]` is set, the person reset encrypted data: re-upload from local data. Shared database: access was lost; delete the local copy |
| `userDeletedZone` | The person deleted the app's data in Settings | Delete local synced data; do **not** recreate the zone automatically |
| `changeTokenExpired` | The stored change token is no longer valid | Discard the token and refetch the zone from scratch. A refetch does not report deletions: afterwards, delete local non-dirty rows of that zone it did not return, and keep dirty rows as new |
| `unknownItem` | The record does not exist on the server | Deleted remotely: decide whether to recreate it or delete it locally |
| `limitExceeded` | The request was too large (too many items or bytes; see `records-and-zones.md`) | Split the batch in half and retry |
| `quotaExceeded` | The person's iCloud storage is full | Stop sending, tell the person once, keep local data |
| `batchRequestFailed` | An atomic batch failed because another item failed | Find the item with a real error in `partialErrorsByItemID` |
| `alreadyShared` | The record already belongs to another share | Fetch and reuse the existing share |
| `assetFileNotFound`, `assetFileModified` | The asset's file was deleted or changed before upload | Rebuild the record with a fresh `CKAsset` and retry |
| `permissionFailure` | No permission (read-only participant, public database security roles) | Do not retry; update the UI |
| `participantMayNeedVerification`, `tooManyParticipants` | Sharing problems | Surface to the person (see `sharing.md`) |
| `invalidArguments` | Malformed request (bad field type, out-of-scope sync engine change) | A bug: log it, do not retry |
| `badContainer`, `missingEntitlement` | Configuration problem | A bug: fix entitlements and container identifiers |
| `operationCancelled` | The operation was cancelled | Ignore |
| `incompatibleVersion` | The server requires a newer app version | Do not retry; ask the person to update |
| `internalError`, `serverRejectedRequest`, `constraintViolation` | Server-side rejection | Do not retry blindly; log it, keep the row dirty, retry later or after an app update |

## Resolving `serverRecordChanged`

The error carries three records:

- `error.serverRecord`: the current server version (with the new change tag);
- `error.clientRecord`: what you tried to save;
- `error.ancestorRecord`: the version your change was based on (may be `nil`).

Merge into the **server** record (it carries the current change tag and every remote edit), then send it again. Saving your own copy again fails with the same error forever.

**Know which fields this device changed.** Track the changed field names on the local row ("dirty keys"), set when the person edits and cleared after a successful upload. Do not rely on `CKRecord.changedKeys()`: if you rebuild the record from system fields and set every field before each send, it lists every field, and the "merge" overwrites all remote edits.

```swift
struct DirtyKeys: Sendable {
    var plain: Set<String> = []
    var encrypted: Set<String> = []
}

/// Start from the server's record, then re-apply only what this device changed.
/// For a field changed on both sides, the local value wins here; compare with
/// error.ancestorRecord to detect that case and apply a domain merge instead
/// (union of tags, max of counters, keep both texts).
func merged(_ error: CKError, dirty: DirtyKeys) -> CKRecord? {
    guard error.code == .serverRecordChanged,
          let server = error.serverRecord,
          let client = error.clientRecord else { return nil }
    for key in dirty.plain {
        server[key] = client[key]
    }
    for key in dirty.encrypted {
        server.encryptedValues[key] = client.encryptedValues[key]
    }
    return server
}
```

Fields set through `encryptedValues` are stored separately from the plain subscript: merge them through `encryptedValues`, never with `server[key]`.

**With `CKSyncEngine`**, do not save the merged record from the delegate. Apply the merged values to the local row, store the server record's system fields, and add `.saveRecord(id)` to the pending changes again (see `sync-engine.md`). Keep the dirty keys through the merge; clear them only when the record appears in `savedRecords`, and **only for keys whose local value still equals the uploaded value**. The person may have edited the row again while the send was in flight: those keys stay dirty, and the record goes back to pending. A per-row edit counter snapshotted when the record is built does the same job.

**The same merge applies to fetched records.** When a fetch brings a newer version of a row that still has dirty keys, store the new system fields but keep the local values of the dirty fields. Otherwise the pending save uploads the server's values and the local edit is lost silently.

## Rules

- **Use `.ifServerRecordUnchanged` for synced records.** `.changedKeys` and `.allKeys` skip the change-tag check and silently overwrite remote edits.
- **Never retry in a tight loop.** Every retry path has a delay.
- **Never show raw CloudKit errors to people.** Map them to states: "Waiting for network", "iCloud storage full", "Sign in to iCloud to sync".
- **Distinguish deletions by the person from errors.** `userDeletedZone`, purged zones and account sign-out are decisions; respect them.
