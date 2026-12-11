# Accounts and privacy

**SDK Version:** all. `encryptedValues`: iOS 15, macOS 12.

## Account status

- Check `try await container.accountStatus()` before features that need iCloud: `.available`, `.noAccount`, `.restricted`, `.couldNotDetermine`, `.temporarilyUnavailable`.
- Observe `.CKAccountChanged` and re-check the status when it fires.
- **The app works without an account.** Keep data locally and show a non-blocking "Sign in to iCloud to sync" state. Never block launch on CloudKit.

## Account changes

When the account signs out or switches:

- The private database now belongs to someone else (or to no one). Data synced from the previous account must not show up for the next one.
- Delete local synced data and sync state (tokens, engine state serialization, system fields, "subscription created" flags), or keep it in a per-account store keyed by the user record ID (`container.userRecordID()`).
- Never upload the previous account's local data into the new account without asking.

`CKSyncEngine` reports these as `.accountChange` events with `.signIn`, `.signOut` and `.switchAccounts` (see `sync-engine.md`).

## Encryption

- Fields set through `record.encryptedValues[key]` are encrypted on the device before upload. With Advanced Data Protection turned on, the keys are available only to the owner and share participants (end-to-end).
- Not available in the public database. `CKAsset` fields are always encrypted and do not go through `encryptedValues`; `CKRecord.Reference` fields are never encrypted.
- Encrypted fields cannot be indexed or queried.
- A field is encrypted or not at the schema level: you cannot move an existing field to encrypted storage; add a new field.
- If the person resets their encrypted data, zones are reported as deleted with reason `.encryptedDataReset` (`CKSyncEngine`) or `zoneNotFound` with `CKErrorUserDidResetEncryptedDataKey` in `userInfo` (raw operations). The `.encryptedDataReset` deletion reason needs iOS 17. On iOS 15–16, use `CKFetchDatabaseChangesOperation` and implement `recordZoneWithIDWasDeletedDueToUserEncryptedDataResetBlock` (re-upload): the async `databaseChanges(since:)` cannot tell a reset from a deletion before iOS 17, and deleting local data there would destroy the only remaining copy. The cloud copy is gone: re-upload from local data.

## Deletion requests

- If the person deletes the app's iCloud data in Settings, the app gets `userDeletedZone` on writes, and a purged zone deletion when fetching database changes (`CKSyncEngine` and raw fetches alike: `purged` from iOS 15, `reason == .purged` from iOS 17). Delete the corresponding local synced state and do not recreate the zone automatically.
- Provide an in-app way to delete the person's CloudKit data (delete the custom zones) when the app offers account deletion.
