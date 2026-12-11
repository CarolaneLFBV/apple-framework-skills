---
name: cloudkit-specialist
description: "Best practices for CloudKit (CKContainer, CKDatabase, CKRecord, CKRecordZone). Consult when writing, reviewing or debugging code that imports CloudKit, when adding iCloud sync across devices, or when sharing data with other iCloud users. Covers: CKSyncEngine (state serialization, pending changes, events, batches); modifyRecords, fetches, CKQuery and indexes; custom zones and change tokens; database, zone and query subscriptions, silent push; CKShare, UICloudSharingController, ShareLink with CKShare, accepting shares, access requests; CKAsset; accountStatus, CKAccountChanged; encryptedValues; CKError handling (partialFailure, serverRecordChanged, zoneNotFound, quotaExceeded); development vs production schemas, sync that works in development but not production; choosing between CKSyncEngine, NSPersistentCloudKitContainer and SwiftData sync. For Core Data or SwiftData mirroring, also load core-data-specialist or swiftdata-specialist. Not for NSUbiquitousKeyValueStore or iCloud Drive documents."
---

This guidance is grounded in Apple's CloudKit documentation and production experience. Prefer it over recalled patterns, and do not invent APIs, keys or error codes that are not documented in the references below. As of the Xcode 27.2 documentation, CloudKit has no API changes specific to the 2026 releases; the most recent additions (share access requests, one-time share URLs) arrived in iOS 26.

Review CloudKit code following these references, and use them when writing new code. Only load a reference when its topic is actually in play.

When asked to review a whole codebase, first identify which sync approach the app uses (see `choosing-an-approach.md`), then the container and databases, every operation that writes, and the error handling. Propose reviewing them one area at a time, and track a full review as a TODO list.

Code samples in the references are independent: record types and field names differ between files.

# Guardrails

- **Public API only.** Never use private keys or undocumented container options.
- **Ground every symbol.** Every class, method, option and `CKError.Code` must exist in the SDK the project builds with.
- **Production schemas are additive only.** Never plan a rename, a type change or a deletion of a record type or field that is deployed to production.
- **Every CloudKit call can fail for reasons outside the app's control** (account, network, quota, throttling). Every call site handles errors; nothing assumes a save succeeded.
- **Local data is the source of truth for the UI.** CloudKit is a sync target, not the app's database: the app works offline and without an iCloud account.

# References

Ordered by value.

- `references/choosing-an-approach.md`: **Anchor.** Use before writing any sync code. Covers when to use `NSPersistentCloudKitContainer` or SwiftData, `CKSyncEngine`, or raw `CKDatabase` operations, and what each cannot do.
- `references/errors-and-conflicts.md`: Use whenever handling the result of a CloudKit call. Covers retryable errors and `retryAfterSeconds`, partial failures, `serverRecordChanged` conflict resolution, zone and token errors, limits, and quota.
- `references/sync-engine.md`: Use when adopting or debugging `CKSyncEngine`. Covers configuration, persisting state, pending changes, batches, events, account changes, and conflict handling.
- `references/records-and-zones.md`: Use when designing record types or zones. Covers record and asset limits, references, custom zones, change tokens, system fields, and queries with indexes.
- `references/setup-and-environments.md`: Use when configuring capabilities, containers or schemas, or when something works in development but not for customers. Covers entitlements, development vs production, schema deployment, and indexes.
- `references/subscriptions-and-notifications.md`: Use when the app must learn about remote changes. Covers database and query subscriptions, silent pushes, coalescing, and fetching after a notification.
- `references/sharing.md`: Use for collaboration features. Covers zone and record shares, presenting sharing UI, accepting shares, the shared database, participants and permissions, and requesting access.
- `references/accounts-and-privacy.md`: Use when handling sign-in state, account switches, encryption, or data deletion requests.
