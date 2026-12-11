# CKSyncEngine

**SDK Version:** iOS 17, iPadOS 17, macOS 14, tvOS 17, watchOS 10, visionOS 1.

`CKSyncEngine` syncs your own local data with the private or shared database. It schedules sends and fetches when system conditions are good (network, battery, signed-in account), manages its own database subscription, retries some transient errors, and reports everything through a delegate. You keep the local store, map it to records, and resolve conflicts.

Requirements: the CloudKit and Remote notifications entitlements (see `setup-and-environments.md`). **Do not use it with the public database.**

## Errors the engine handles

It retries `notAuthenticated`, `accountTemporarilyUnavailable`, `networkFailure`, `networkUnavailable`, `requestRateLimited`, `serviceUnavailable` and `zoneBusy` by itself. Every other error, including `serverRecordChanged`, `zoneNotFound`, `unknownItem`, `quotaExceeded` and `serverResponseLost`, comes back to you in the events.

## Setup

- **Create the engine early in launch**, once per database (one for private, one for shared if you support sharing). It stays dormant without an account and starts by itself when one appears.
- **Persist the state.** The engine gives you an opaque `CKSyncEngine.State.Serialization` in `.stateUpdate` events. Save it every time, and pass the last saved value back in the configuration at launch. Without it, the engine refetches everything and forgets pending changes.
- **Track dirty state locally too.** Pending changes live in the engine's state, which is reset on account changes (below). Keep a "needs upload" flag (and the changed field names, see `errors-and-conflicts.md`) on your local rows so pending changes can always be rebuilt.

## Sample

This is a **private-database** controller. A shared-database controller must never add `.saveZone` (participants cannot create zones there) and treats `zoneNotFound` as lost access. In both, key local data by the full `CKRecordZone.ID` (zoneName + ownerName) and full `CKRecord.ID`, never by names alone. Keep the controller alive for the app's lifetime.

`CKSyncEngineDelegate` is `Sendable`, so the delegate is an actor (as in Apple's sample code) or an immutable `Sendable` class. `LocalStore` stands for your persistence and must be `Sendable` (here, an actor).

```swift
import CloudKit

actor SyncController: CKSyncEngineDelegate {
    private let store: LocalStore
    private let database: CKDatabase
    private var engine: CKSyncEngine?

    init(store: LocalStore, container: CKContainer) {
        self.store = store
        self.database = container.privateCloudDatabase
    }

    /// Call once at launch.
    func start() async {
        guard engine == nil else { return }
        let state = await store.loadSyncState()
        guard engine == nil else { return }            // actor reentrancy across the await
        let engine = CKSyncEngine(CKSyncEngine.Configuration(
            database: database, stateSerialization: state, delegate: self))
        self.engine = engine
        await requeueDirtyRows(engine)
    }

    /// Failed changes leave the pending list: re-add dirty rows and tombstones at launch
    /// (and, with backoff, on foreground after a quota or server error clears).
    func requeueDirtyRows(_ engine: CKSyncEngine) async {
        let pending = Set(engine.state.pendingRecordZoneChanges)
        let saves = await store.recordIDsNeedingUpload().map { CKSyncEngine.PendingRecordZoneChange.saveRecord($0) }
        let deletes = await store.tombstones().map { CKSyncEngine.PendingRecordZoneChange.deleteRecord($0) }
        engine.state.add(pendingRecordZoneChanges: (saves + deletes).filter { !pending.contains($0) })
    }

    /// Drop pending changes for a zone that no longer exists, so they are not sent forever.
    func dropPendingChanges(in zoneID: CKRecordZone.ID, syncEngine: CKSyncEngine) {
        let stale = syncEngine.state.pendingRecordZoneChanges.filter {
            switch $0 {
            case .saveRecord(let id), .deleteRecord(let id): id.zoneID == zoneID
            @unknown default: false
            }
        }
        syncEngine.state.remove(pendingRecordZoneChanges: stale)
    }

    func noteLocalChange(_ id: CKRecord.ID) {
        engine?.state.add(pendingRecordZoneChanges: [.saveRecord(id)])
    }

    func handleEvent(_ event: CKSyncEngine.Event, syncEngine: CKSyncEngine) async {
        switch event {
        case .stateUpdate(let update):
            await store.saveSyncState(update.stateSerialization)

        case .accountChange(let change):
            switch change.changeType {
            case .signIn:
                // Pending changes were cleared: recreate the zones, then rebuild
                // pending saves from local dirty rows.
                let zones = await store.zoneIDs()
                syncEngine.state.add(pendingDatabaseChanges: zones.map { .saveZone(CKRecordZone(zoneID: $0)) })
                let ids = await store.recordIDsNeedingUpload()
                syncEngine.state.add(pendingRecordZoneChanges: ids.map { .saveRecord($0) })
            case .signOut, .switchAccounts:
                // It belonged to the previous account. This also discards edits that were never
                // uploaded; for user-authored data, prefer a per-account store keyed by the previous
                // user record ID (associated values of .signOut / .switchAccounts).
                // Clear rows, system fields, dirty keys, tombstones and zone flags.
                await store.deleteAllSyncedData()
            @unknown default:
                break
            }

        case .fetchedDatabaseChanges(let changes):
            for modification in changes.modifications {
                await store.markZoneKnown(modification.zoneID)
            }
            for deletion in changes.deletions {
                switch deletion.reason {
                case .deleted, .purged:
                    // Deleted from another device, or the person removed the app's data in Settings.
                    await store.deleteLocalData(in: deletion.zoneID)  // rows, tombstones, zone flag
                    dropPendingChanges(in: deletion.zoneID, syncEngine: syncEngine)
                case .encryptedDataReset:
                    // The cloud copy is gone; local data is still valid. Re-upload it.
                    // Mark every row fully dirty so failed re-uploads are retried later.
                    await store.clearSystemFieldsAndMarkAllDirty(in: deletion.zoneID)
                    syncEngine.state.add(pendingDatabaseChanges: [.saveZone(CKRecordZone(zoneID: deletion.zoneID))])
                    let ids = await store.recordIDs(in: deletion.zoneID)
                    syncEngine.state.add(pendingRecordZoneChanges: ids.map { .saveRecord($0) })
                @unknown default:
                    break
                }
            }

        case .fetchedRecordZoneChanges(let changes):
            for zoneID in Set(changes.modifications.map(\.record.recordID.zoneID)) {
                await store.markZoneKnown(zoneID)
            }
            for modification in changes.modifications {
                // Store system fields; keep local values for dirty keys (see errors-and-conflicts.md).
                // With sharing, CKShare records arrive here too
                // (recordType == CKRecord.SystemType.share): route them separately.
                // Persist durably before returning: the next .stateUpdate advances the token.
                await store.apply(modification.record)
            }
            for deletion in changes.deletions {
                await store.delete(deletion.recordID)
            }

        case .sentRecordZoneChanges(let sent):
            for record in sent.savedRecords {
                // Store system fields; clear only the dirty keys whose local value still equals
                // the uploaded value. Returns true if the row was edited again during the send.
                if await store.didUpload(record) {
                    syncEngine.state.add(pendingRecordZoneChanges: [.saveRecord(record.recordID)])
                }
            }
            for id in sent.deletedRecordIDs {
                await store.didDeleteRemotely(id)
            }
            for failure in sent.failedRecordSaves {
                await handle(failure, syncEngine: syncEngine)
            }
            for (id, error) in sent.failedRecordDeletes {
                switch error.code {
                case .unknownItem, .zoneNotFound, .userDeletedZone:
                    await store.clearTombstone(id)         // already gone on the server
                default:
                    // Keep the local tombstone; requeueDirtyRows re-adds it later with backoff.
                    // Never re-add inline: the engine already retains recoverable failures,
                    // and permanent ones (permissionFailure) would loop.
                    await store.log(error, for: id)
                }
            }

        case .sentDatabaseChanges(let sent):
            for zone in sent.savedZones {
                await store.markZoneKnown(zone.zoneID)
            }
            for failure in sent.failedZoneSaves {
                await store.log(failure.error, for: failure.zone.zoneID)   // e.g. quotaExceeded
            }

        default:
            break
        }
    }

    func nextRecordZoneChangeBatch(_ context: CKSyncEngine.SendChangesContext,
                                   syncEngine: CKSyncEngine) async -> CKSyncEngine.RecordZoneChangeBatch? {
        let pending = syncEngine.state.pendingRecordZoneChanges.filter { context.options.scope.contains($0) }
        let store = self.store
        return await CKSyncEngine.RecordZoneChangeBatch(pendingChanges: pending) { recordID in
            guard let record = await store.record(for: recordID) else {
                // nil only skips the change: remove it, or it is offered again on every send.
                syncEngine.state.remove(pendingRecordZoneChanges: [.saveRecord(recordID)])
                return nil
            }
            return record
        }
    }

    private func handle(_ failure: CKSyncEngine.Event.SentRecordZoneChanges.FailedRecordSave,
                        syncEngine: CKSyncEngine) async {
        let id = failure.record.recordID
        switch failure.error.code {
        case .serverRecordChanged:
            guard let server = failure.error.serverRecord else { return }
            // Merge into the local row and keep the server's system fields
            // (see errors-and-conflicts.md), then send again.
            await store.merge(server)
            syncEngine.state.add(pendingRecordZoneChanges: [.saveRecord(id)])
        case .zoneNotFound:
            // Private database only. The zone may never have been created, or another device
            // may have deleted it and this device has not fetched that yet. Recreate it only
            // if this device has never seen the zone on the server (a per-account "zone known"
            // flag set from savedZones AND from any fetched change in that zone); otherwise
            // wait for the next fetch to report the deletion.
            guard await !store.zoneIsKnown(id.zoneID) else { return }
            await store.clearSystemFields(in: id.zoneID)  // they belong to the missing zone
            syncEngine.state.add(pendingDatabaseChanges: [.saveZone(CKRecordZone(zoneID: id.zoneID))])
            syncEngine.state.add(pendingRecordZoneChanges: [.saveRecord(id)])
        case .userDeletedZone:
            // The person deleted the app's data in Settings: never recreate.
            await store.deleteLocalData(in: id.zoneID)
            dropPendingChanges(in: id.zoneID, syncEngine: syncEngine)
        case .unknownItem:
            // Deleted on the server since the last fetch: recreate it (as here) or delete it locally.
            await store.clearSystemFields(of: id)
            syncEngine.state.add(pendingRecordZoneChanges: [.saveRecord(id)])
        case .serverResponseLost, .batchRequestFailed:
            // Failed saves leave the pending list: re-add them, or sync stalls silently.
            // Keep a per-row retry count and back off; the engine does not throttle these.
            // (batchRequestFailed only occurs with atomicByZone batches.)
            guard await store.shouldRetry(id) else { return }
            syncEngine.state.add(pendingRecordZoneChanges: [.saveRecord(id)])
        case .quotaExceeded:
            await store.markQuotaExceeded()                // keep data local, tell the person once
        default:
            await store.log(failure.error, for: id)        // the row stays dirty and can be re-added later
        }
    }
}
```

The `store` methods are placeholders for your own persistence layer.

## Rules

- **Tell the engine about every local change** with `state.add(pendingRecordZoneChanges:)` (and `pendingDatabaseChanges` for zones). It schedules a send by itself.
- **Build batches with `RecordZoneChangeBatch(pendingChanges:recordProvider:)`.** It caps the batch size (250 records per Apple's CKSyncEngine documentation) and leaves the rest pending. A `nil` from the record provider skips the change; Apple's sample removes it from the state explicitly, as above. Include only changes within `context.options.scope`, or the send fails with `invalidArguments`.
- **Store system fields after every save and fetch.** Keep the record's system fields (`encodeSystemFields(with:)`) with your local row, and rebuild records from them when sending. A record built without them has no change tag and conflicts on every save.
- **Some failed saves leave the pending list.** A save that fails with an error the engine does not retry (anything outside "Errors the engine handles") is no longer pending. Re-add the ones you still want to send, with backoff. Also re-add dirty rows that are not pending at launch (`requeueDirtyRows` above), or rows that failed once stay unsent until the next edit.
- **Clear dirty keys only for what was uploaded.** A row edited again while its save was in flight keeps those keys dirty and goes back to pending.
- **Every locally created row starts dirty.** Sign-in and launch rebuild pending changes from dirty rows only, so a row that was never marked dirty is never uploaded.
- **Never overwrite dirty fields with fetched values.** Apply the server's system fields, keep the local values of fields not yet uploaded.
- **Create zones before their records.** Add `.saveZone` for each custom zone on first use and after every sign-in, since the engine's state was reset.
- **Keep asset files until the save is confirmed.** The engine may send later than the batch is built; delete the file only after the record appears in `savedRecords`, or the send fails with `assetFileNotFound`.
- **Never save directly to the database from the delegate.** Resolve conflicts locally and re-add the change as pending.
- **Handle zone deletions from `.fetchedDatabaseChanges`.** Ignoring them leaves deleted data on the device, and the next send gets `zoneNotFound`. Recreating the zone then would re-upload data the person just deleted.
- **In the shared database, `zoneNotFound` means lost access.** Participants cannot create zones there: delete the local copy instead of recreating the zone.
- **Account changes reset the engine.** On any account change the engine clears its pending database and record zone changes, and several changes while the app was not running arrive as one event. Rebuild pending changes from local dirty state, and keep persisting the `.stateUpdate` that follows.
- **Manual sync is for explicit actions only.** `fetchChanges()` / `sendChanges()` suit pull-to-refresh or "sync now"; do not call them on a timer, and never from inside `handleEvent`.
- **Events are delivered serially.** Do not block inside `handleEvent` or `nextRecordZoneChangeBatch`.
- **Tests:** set `Configuration.automaticallySync = false` and drive syncs with `fetchChanges()` / `sendChanges()`.
