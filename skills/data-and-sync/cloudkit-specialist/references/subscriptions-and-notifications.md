# Subscriptions and notifications

**SDK Version:** `CKDatabaseSubscription`, `CKQuerySubscription`, `CKRecordZoneSubscription`: iOS 10.

Subscriptions tell CloudKit to send a push notification when data changes. The notification says "something changed", never "here is the change": the app then fetches the changes.

## Which subscription

| Database | Subscription | Use |
| --- | --- | --- |
| Private, shared | `CKDatabaseSubscription` | Any change in any custom zone; then fetch database changes, then zone changes |
| Private | `CKRecordZoneSubscription` | Changes in one custom zone only |
| Public (also private zones) | `CKQuerySubscription` | Records matching a predicate are created, updated or deleted |

Silent pushes from public-database query subscriptions are heavily throttled; for public data, visible notifications (`title` / `alertBody` on the notification info) are the usual choice.

`CKSyncEngine` and `NSPersistentCloudKitContainer` create and manage their own database subscriptions and handle the pushes: do not add your own subscriptions or `didReceiveRemoteNotification` fetch code for those databases.

## Silent pushes

- Set `notificationInfo.shouldSendContentAvailable = true` and no alert, sound or badge, so the push wakes the app in the background.
- Handle it in `application(_:didReceiveRemoteNotification:fetchCompletionHandler:)` (or the async variant): fetch changes, then call the completion handler with the result. Use `CKNotification(fromRemoteNotificationDictionary:)` and its `subscriptionID` to route the push to the right database.
- Call `UIApplication.shared.registerForRemoteNotifications()` at launch; silent pushes do not need the person's permission.

## Rules

- **Notifications are coalesced and can be dropped.** The system may deliver one push for many changes, deliver late, or not at all (low power, the app force-quit). Always fetch with your stored token, and also fetch at launch and when returning to the foreground.
- **Fetching is idempotent with tokens.** Fetching after every push and at every launch is safe: unchanged tokens return nothing.
- **Create subscriptions once per account and environment.** Use fixed subscription IDs. Subscriptions belong to the signed-in account and to the environment: reset any local "subscription created" flag on account changes, or check with `allSubscriptions()` / `subscription(for:)` before saving.
- **Pushes are less reliable in the simulator.** Trigger fetches manually when testing sync logic, and test push delivery on devices.
