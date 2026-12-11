# Setup and environments

**SDK Version:** all

## Capabilities

- **iCloud** capability with **CloudKit** checked, and a container (`iCloud.<reverse-dns>`). The container identifier is permanent; it cannot be deleted or renamed.
- **Background Modes** › **Remote notifications**, for silent pushes about remote changes.
- **Push Notifications** capability (the `aps-environment` entitlement).
- **Name the container explicitly** with `CKContainer(identifier:)`, and use the same identifier everywhere (app, extensions, sync engine, sharing). Do not rely on how `CKContainer.default()` picks a container when the app has several.

## Development and production

Every container has two environments with separate schemas and data:

| Build | Environment |
| --- | --- |
| Development-signed builds (run from Xcode) | Development |
| TestFlight and App Store builds | Production, always |
| Ad Hoc, Enterprise and Developer ID exports | Chosen at export ("iCloud container environment"); use Production for anything resembling a release |

- **Schemas are created in development**, either just-in-time (saving records creates record types and fields) or in the CloudKit Console, or with the CloudKit Schema Language. Core Data and SwiftData apps run `initializeCloudKitSchema()` in development first (see the core-data-specialist and swiftdata-specialist skills).
- **Deploy the schema to production before releasing** (CloudKit Console › Deploy Schema Changes). Production rejects record types and fields it does not know: a TestFlight or App Store build against a schema that lacks them fails.
- **Production is additive only.** After deployment, record types and fields cannot be deleted, renamed or retyped. Plan names carefully; version data with new fields or record types instead.
- **Indexes are schema too.** A query that works in development (where you added an index) fails in production until that index is deployed. Add the indexes you need before the first release.
- **Test against production before release.** A TestFlight build is the first build that talks to production by default. To point a debug build at production, set the `com.apple.developer.icloud-container-environment` entitlement to `Production`.

## Public database security roles

Public database access is controlled per record type by security roles (World, Authenticated, Creator) set in the CloudKit Console. Check them before release: the defaults may allow more or less than the app expects, and a mismatch shows up as `permissionFailure`.

## CloudKit Console

Use it to inspect records, logs, schema, indexes and telemetry per environment. Server logs show the exact error for failed requests, including ones the app only sees as `partialFailure`.

## Containers shared between apps

Several apps from the same team can share a container by listing the same identifier. They share every database and the schema: coordinate schema changes between the apps.
