# CloudKit mirroring

**SDK Version:** `NSPersistentCloudKitContainer`: iOS 13, macOS 10.15. Shared database: iOS 15. Public database: iOS 14.

`NSPersistentCloudKitContainer` mirrors one or more stores to CloudKit. Each store description maps to one database (`cloudKitContainerOptions.databaseScope`: `.private`, `.shared` or `.public`).

## Setup

1. Capabilities: **iCloud** with CloudKit and a container, **Push Notifications** (the `aps-environment` entitlement), and **Background Modes** › **Remote notifications**.
2. Use `NSPersistentCloudKitContainer` instead of `NSPersistentContainer`, and set `cloudKitContainerOptions` on each store description that syncs.
3. Persistent history tracking is required on synced stores; set `NSPersistentHistoryTrackingKey` explicitly (and the remote change notification option to react to imports).
4. Set `viewContext.automaticallyMergesChangesFromParent = true` and a merge policy.

## App extensions

Only the main app mirrors. Extensions (widgets, share extensions) that open the same App Group store use it with history tracking and remote change notifications, and set `description.cloudKitContainerOptions = nil`. Several processes mirroring one store produce duplicate exports and conflicts.

## Model constraints

From Apple's CloudKit model rules:

- **No uniqueness constraints** on synced entities. Deduplicate in code after imports (history processing).
- **Every relationship optional, and every relationship with an inverse.**
- **No `.deny` delete rule.**
- **No `Undefined` or `objectID` attribute types.**
- **Use configurations** to separate local-only entities from synced ones: put each set in its own configuration and store description. Entities in one configuration must not have relationships to entities in another configuration.

Xcode's model validation for CloudKit also flags non-optional attributes without default values and ordered relationships: give attributes defaults (or make them optional) and avoid ordered relationships in synced entities.

## Schema

- In development, call `try container.initializeCloudKitSchema()` (debug builds only) after loading the stores, so the record types exist in the development environment. Then check them in the CloudKit Console.
- **Promote the schema to production before releasing.** A production build talks to the production environment; without promotion, sync fails there.
- **Production schemas are additive only.** You cannot rename or delete record types and fields, or change field types, in production. Apple's options: additive changes only, a `version` attribute that older clients use to ignore new data, or a new store or container. A Renaming ID in the model does not help here: it creates a new field.

## Behavior

- Sync is asynchronous and eventual. Never block UI on "synced".
- Observe `NSPersistentCloudKitContainer.eventChangedNotification` to show sync state or surface errors (for example `CKError.quotaExceeded`).
- Imports arrive as remote changes: process them with persistent history (see `persistent-history.md`).
- Do not purge persistent history aggressively: the mirroring uses it to export local changes.

## Sharing

For collaboration (iOS 15+), add a store for the `.shared` scope and use `share(_:to:)` and `UICloudSharingController` / `ShareLink`. Shared records live in the other person's zone: test with two Apple Accounts.
