# Migrations

**SDK Version:** all. Staged migration (`NSStagedMigrationManager`): iOS 17, macOS 14.

A store opened with a different model than the one it was created with must migrate. `NSPersistentContainer` enables automatic lightweight migration by default (`shouldMigrateStoreAutomatically` and `shouldInferMappingModelAutomatically` are `true` on its store descriptions).

## Rules

- **CloudKit-synced entities: additive changes only.** Once the CloudKit schema is in production, record types and fields cannot be renamed or deleted: no renames (even with a Renaming ID), deletions or type changes. Use additive changes, a `version` attribute, or a new store or container (see `cloudkit.md`).
- **Never edit a shipped model version.** Editor › Add Model Version, make the changes in the new version, and set it as current. Editing the shipped version makes existing stores incompatible.
- **Lightweight covers additive and simple changes:** adding entities and attributes (optional, or with a default value), making a required attribute optional, renaming with a **Renaming ID**, changing some relationship cardinalities. Anything else (splitting data, changing types, computing values) needs a staged migration or a mapping model.
- **Rename with the Renaming ID, never by delete-and-add.** Set the new attribute's or entity's Renaming ID to the old name in the model editor; otherwise the data is dropped.
- **Adding a required attribute without a default fails the migration.** Give it a default value in the model, or make it optional.
- **Uniqueness constraints on existing data:** adding a constraint to data with duplicates fails; deduplicate in a staged migration step first.
- **Test the update path** with a store created by the previous App Store build, not a fresh install.

## Staged migration (iOS 17+)

`NSStagedMigrationManager` chains lightweight and custom stages across model versions, with `willMigrateHandler` / `didMigrateHandler` closures for code between them. Pass it on the store description:

```swift
// Load each version's .mom file explicitly from inside Model.momd; checksum: see below
let momd = Bundle.main.url(forResource: "Model", withExtension: "momd")!
let v1 = NSManagedObjectModelReference(fileURL: momd.appending(component: "Model.mom"), versionChecksum: "…")
let v2 = NSManagedObjectModelReference(fileURL: momd.appending(component: "Model 2.mom"), versionChecksum: "…")
let v3 = NSManagedObjectModelReference(fileURL: momd.appending(component: "Model 3.mom"), versionChecksum: "…")

let stage = NSCustomMigrationStage(migratingFrom: v1, to: v2)
stage.willMigrateHandler = { migrationManager, currentStage in
    guard let container = migrationManager.container else { return }
    let context = container.newBackgroundContext()
    try context.performAndWait {
        // Prepare data with the old model (for example deduplicate before a new constraint)
        if context.hasChanges { try context.save() }
    }
}

stage.didMigrateHandler = { migrationManager, currentStage in
    // Runs with the new model: fill computed values, link data, etc.
}

// v2 → v3 needs no code. v2 already belongs to the custom stage: list only v3 here
let lightweight = NSLightweightMigrationStage([v3.versionChecksum])

let manager = NSStagedMigrationManager([stage, lightweight])
description.setOption(manager, forKey: NSPersistentStoreStagedMigrationManagerOptionKey)
```

**Each model version's checksum appears in exactly one stage.** Never repeat a custom stage's endpoint in a lightweight stage, or loading fails with "Duplicate version checksums across stages detected". Every shipped version must be covered, from the oldest to the current one. Verify the chain with fixture stores from each shipped version (see `testing-and-debugging.md`).

The version checksum of each version is `NSManagedObjectModel.versionChecksum`; it is also in the compiled model's `VersionInfo.plist` and in Xcode's build log. `NSPersistentContainer` already enables automatic migration and mapping inference on its store descriptions (`NSMigratePersistentStoresAutomaticallyOption`, `NSInferMappingModelAutomaticallyOption`); keep them on with a staged manager. Inside handlers, use the entity names and key-value coding: the generated subclasses describe the current model, not the old one.

## Before iOS 17

Use a mapping model (`.xcmappingmodel`) with an `NSEntityMigrationPolicy` subclass for custom logic, or migrate in several steps by opening the store with each intermediate model in sequence. Heavyweight migrations load data in memory: test with the largest realistic store.

## Failure handling

A migration error surfaces in `loadPersistentStores`'s completion. Do not delete the store: show a recovery screen, keep the file, and offer support or export. Do not assume the store is untouched after a failure: staged migrations apply stages in turn, and handlers save into the migrating store, so a failure can leave it at an intermediate version. If rollback matters, copy the store first with `replacePersistentStore` (see `stack-and-contexts.md`).
