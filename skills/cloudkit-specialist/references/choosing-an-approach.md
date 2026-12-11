# Choosing an approach

**SDK Version:** `NSPersistentCloudKitContainer`: iOS 13. SwiftData sync: iOS 17. `CKSyncEngine`: iOS 17, macOS 14.

Apple offers three levels. Pick the highest one that fits; each level down means more sync code to write and test.

| Approach | You get | You give up |
| --- | --- | --- |
| **SwiftData** with CloudKit | Local store and sync with almost no code | Private database only (check the current SDK if sharing is needed); schema constraints (no uniqueness, optional relationships); limited control over sync timing and conflicts |
| **`NSPersistentCloudKitContainer`** (Core Data) | Local store and sync; private, shared and public databases | Core Data's model constraints for CloudKit; conflicts with the server are resolved by the mirroring itself (effectively last writer wins), with little control over sync timing |
| **`CKSyncEngine`** | Your own local persistence (SQLite, files, GRDB…) with scheduling, push handling, retries and account handling done for you | You write record mapping, conflict resolution, and state persistence; **not for the public database** |
| **Raw `CKDatabase` operations** | Full control (public database, queries, custom flows) | You handle scheduling, retries, throttling, push, tokens and account changes yourself |

## Rules

- **Do not mix approaches on the same zone.** `NSPersistentCloudKitContainer` owns its zone (`com.apple.coredata.cloudkit.zone`) and record format (`CD_` prefixed record types and fields). Writing to it with raw operations or a sync engine corrupts the mirror.
- **Turn off automatic mirroring in a local-only store.** If the local store for `CKSyncEngine` or raw operations is SwiftData, create it with `ModelConfiguration(cloudKitDatabase: .none)`. If it is Core Data, use `NSPersistentContainer`, or set `cloudKitContainerOptions = nil`. Otherwise the framework mirrors the same data into the container by itself, because the CloudKit entitlement is present.
- **Public data is not synced data.** The public database is shared by every user: use queries and query subscriptions on it, not a sync engine. `CKSyncEngine` must not be used with the public database.
- **Prefer `CKSyncEngine` over hand-written sync.** It schedules work under good system conditions, handles push notifications, retries transient errors, and tracks account changes. A hand-written engine has to reimplement all of this.
- **Moving between approaches is a data migration.** The record formats differ. Plan the move (for example a new zone or container) before shipping the first version.
