# Changes in the 27 SDKs

**SDK Version:** `UNMutableNotificationContent.appEntityIdentifiers`: iOS, iPadOS, macOS, Mac Catalyst, tvOS, visionOS, watchOS 27.

## `appEntityIdentifiers`

```swift
var appEntityIdentifiers: [EntityIdentifier] { get set }
```

- A new property on `UNMutableNotificationContent`, declared in the cross-import overlay between UserNotifications and App Intents (import both).
- It associates a notification with your App Intents entities (`EntityIdentifier`). The purpose (presumably letting Apple Intelligence and Siri relate the notification to your app's data) is not documented yet.
- The 27.2 documentation gives only the declaration: use it to link notifications to entities you already expose with App Intents, and don't rely on specific Siri behavior until Apple documents it.

```swift
if #available(iOS 27.0, macOS 27.0, watchOS 27.0, tvOS 27.0, visionOS 27.0, *) {
    content.appEntityIdentifiers = [EntityIdentifier(for: order)]   // order: an AppEntity
}
```

`EntityIdentifier(for:)` builds the identifier from an `AppEntity` value; `EntityIdentifier(for:identifier:)` builds it from the entity type and an ID when you don't have the entity at hand.

## Release notes

- The iOS 27 release notes list a fix (179179362) for critical alerts being turned on automatically for apps that request notification permission. No code change. Don't treat a critical-alert switch seen on a beta device as proof that the entitlement or the `.criticalAlert` request works.

## No other API changes

Apple's UserNotifications updates page has no 2026 section; the notification UI changes in iOS 27 (for example where banners appear) need no code changes.
