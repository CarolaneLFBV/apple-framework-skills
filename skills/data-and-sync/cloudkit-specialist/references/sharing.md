# Sharing

**SDK Version:** `CKShare`: iOS 10. Zone-wide shares: iOS 15. `ShareLink` with `CKShareTransferRepresentation`: iOS 16. `NSItemProvider.registerCKShare(container:allowedSharingOptions:preparationHandler:)`: iOS 16. Access requests (`CKShareRequestAccessOperation`, `allowsAccessRequests`): iOS 26.

A `CKShare` lets other iCloud users access records from the owner's private database. Participants see those records in **their shared database**, in a zone that belongs to the owner.

## Two kinds of shares

- **Record share:** `CKShare(rootRecord:)`. Shares the root record and every record whose `parent` points (directly or indirectly) to it. Set `record.setParent(_:)` on children; reference fields alone do not share anything.
- **Zone share:** `CKShare(recordZoneID:)` (iOS 15+). Shares every record in a custom zone; its record name is `CKRecordNameZoneWideShare`. Simpler for "share a whole list or project": one zone per shared unit of data.

Shares only work in **custom zones** of the private database.

## Creating a share

- **Save the share and its root record in the same `modifyRecords` call.** `CKShare(rootRecord:)` changes the root record's `share` field locally, so the root record must be saved again anyway. In a `CKSyncEngine` app, store the returned system fields of the root record afterwards, or the engine's next save of it conflicts.
- A record can belong to only one share: a second share fails with `alreadyShared`. Fetch and reuse the existing share.
- Set `share[CKShare.SystemFieldKey.title]` (and a thumbnail) so the invitation shows something meaningful.
- Choose `publicPermission` (`.none` for invited people only, `.readOnly` / `.readWrite` for anyone with the link) deliberately.
- A share has a limited number of participants (100 per Apple's documentation); `tooManyParticipants` reports it.

## Presenting the sharing UI

- SwiftUI: `ShareLink(item:preview:)` with a `Transferable` type exposing a `CKShareTransferRepresentation`.
- UIKit, new share: `UIActivityViewController` with an `NSItemProvider` on which you call `registerCKShare(container:allowedSharingOptions:preparationHandler:)`. `UICloudSharingController(preparationHandler:)` is deprecated since iOS 17.
- UIKit, existing share: `UICloudSharingController(share:container:)` to manage participants and permissions.
- AppKit: `NSSharingServicePicker` with an item provider registered the same way.

## Accepting shares

- The app needs `CKSharingSupported` set to `YES` in Info.plist, or the system does not open it for the invitation.
- Scene-based apps, **including SwiftUI apps**, receive the share in the scene delegate: `windowScene(_:userDidAcceptCloudKitShareWith:)`. In SwiftUI, return a `UISceneConfiguration` whose `delegateClass` implements it from `application(_:configurationForConnecting:options:)` in your app delegate adaptor; `application(_:userDidAcceptCloudKitShareWith:)` on the app delegate is not called with the scene lifecycle.
- AppKit apps receive it in `NSApplicationDelegate.application(_:userDidAcceptCloudKitShareWith:)`.
- Accept with `CKAcceptSharesOperation` or `container.accept(_:)` on `CKContainer(identifier: metadata.containerIdentifier)`, not `CKContainer.default()`.
- After accepting, fetch the shared database's changes: the owner's zone appears there.

## Access requests (iOS 26+)

- Owner side: set `share.allowsAccessRequests = true` (default `false`; otherwise the server rejects requests). Only the owner or an administrator may change it: CloudKit raises an exception (a crash, not an error) otherwise, so check the participant's role first. Review `share.requesters`, then add them as participants, or call `denyRequesters(_:)` / `blockRequesters(_:)`. Manage blocks with `blockedIdentities` and `unblockIdentities(_:)`.
- Requester side: a person who opens a share link they were not invited to asks for access with `CKShareRequestAccessOperation(shareURLs:)`.
- `CKShare.oneTimeURL(for:)` (iOS 26) produces a single-use share URL for a participant; Apple documents only its signature, so check its behavior before relying on it.

## Rules

- **Identify zones and records by their full IDs.** Persist and compare the full `CKRecordZone.ID` (zoneName + ownerName) and the full `CKRecord.ID`; never key by zoneName or recordName alone. In the shared database, zones from different owners often share a name.
- **Two databases, two sync paths.** Sync the shared database like the private one (a second `CKSyncEngine`, or a second store description with `.shared` scope in Core Data).
- **Participants can lose access at any time.** Handle the zone disappearing from the shared database (removed participant, deleted share) by removing local copies.
- **Ownership rules.** Only the owner can delete the root record. A participant who deletes the share only removes themselves.
- **Writes from participants need `.readWrite` permission.** Check `share.currentUserParticipant?.permission` before offering editing.
- **Test with two Apple Accounts on two devices.** Sharing cannot be tested meaningfully with one account.
