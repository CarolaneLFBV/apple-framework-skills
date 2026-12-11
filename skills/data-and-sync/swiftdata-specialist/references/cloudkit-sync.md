# CloudKit sync

**SDK Version:** iOS 17, macOS 14 and later

SwiftData syncs the **private database only** (no shared or public database) through Core Data's `NSPersistentCloudKitContainer`. Sync turns on automatically when the app has the iCloud capability with CloudKit: SwiftData reads the entitlements and uses the **first** container identifier it finds.

## Setup

1. **iCloud** capability with CloudKit and a container.
2. **Background Modes** with **Remote notifications**, so changes arrive silently.
3. If the app has several containers, pick one explicitly: `ModelConfiguration(cloudKitDatabase: .private("iCloud.com.example.app"))`.

## Schema constraints

- **No uniqueness.** CloudKit cannot enforce `.unique` or `#Unique`, and a schema that uses them fails to load when sync is on (`ModelContainer` throws). Deduplicate in code instead, for example after history processing.
- **All relationships optional.** Including to-many: `var lines: [OrderLine]? = []`.
- **Every relationship needs an inverse.** Declare it with `@Relationship(inverse:)` when SwiftData cannot infer it (for example, two relationships to the same type). Without one, CloudKit mirroring rejects the model and the container fails to load.
- **No `.deny` delete rule.**
- **Give every non-optional attribute a default value on its declaration** (`var title: String = ""`), a requirement of Core Data's CloudKit mirroring. A value assigned only in `init` does not count.
- **Additive changes only once in production** (see "Migrations with CloudKit" below).

## Initializing the development schema

In debug builds only (`#if DEBUG`), before creating the `ModelContainer`:

1. Inside an `autoreleasepool`, build an `NSPersistentStoreDescription` from the `ModelConfiguration`'s `url`, set its `cloudKitContainerOptions` to your container identifier, and set `shouldAddStoreAsynchronously = false`.
2. Create the Core Data model with `NSManagedObjectModel.makeManagedObjectModel(for: [YourModel.self, …])` and an `NSPersistentCloudKitContainer` with it; load the store.
3. Call `try container.initializeCloudKitSchema()`, then remove the store from the persistent store coordinator. Then check the record types in the CloudKit Console and **promote the schema to production before releasing**: a production build against an unpromoted schema does not sync.

## Opting out

`ModelConfiguration(cloudKitDatabase: .none)` disables automatic sync. Use it when the app already uses CloudKit for something else (with its own schema), or when a local cache must never sync. Otherwise SwiftData may try to sync into a container whose schema it does not own.

## Migrations with CloudKit

Once the schema is in production, the only safe changes are **new models and new optional or defaulted properties**. Renames (even with `originalName`), type changes, removals and new uniqueness constraints are not supported: other devices running older versions keep writing the old fields, and data is lost. Design the first production schema carefully.

## Rules

- **Sync is eventual.** Do not show "saved to iCloud" after `save()`; nothing guarantees timing.
- **Treat incoming changes as external.** They arrive in the store without going through your code. Use `@Query` (which updates) or history processing (see `history.md`) to react to them.
- **Test with two devices on the same Apple Account**, including one offline while the other edits.
