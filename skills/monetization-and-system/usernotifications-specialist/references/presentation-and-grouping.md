# Presentation and grouping

**SDK Version:** `interruptionLevel`, `relevanceScore`: iOS 15. `filterCriteria`: iOS 16. `threadIdentifier`: iOS 10 (visual grouping by thread from iOS 12). `summaryArgument`, `summaryArgumentCount`: iOS 12, deprecated in iOS 15 and ignored. Notification content extensions: iOS 10, macOS 11, Mac Catalyst, visionOS (not watchOS or tvOS).

## Interruption levels

| Level (`UNNotificationInterruptionLevel`, push `interruption-level`) | Behavior |
| --- | --- |
| `.passive` | No sound or light-up; added to the list |
| `.active` (default) | Standard |
| `.timeSensitive` | Can break through Focus and scheduled summary; needs the Time Sensitive capability; people can turn it off |
| `.critical` | Bypasses mute and Focus; needs the critical alerts entitlement and authorization |

Use `.timeSensitive` only for things that matter now (a delivery at the door, a security alert); overuse teaches people to turn it off.

## Grouping and summaries

- `threadIdentifier` (push `thread-id`) groups related notifications (one conversation, one order). Without it, the system groups by app.
- `summaryArgument` and `summaryArgumentCount` are deprecated since iOS 15 and ignored by the system: don't use them in new code.
- `relevanceScore` (0 to 1) helps the system pick the featured notification in a scheduled summary.
- `filterCriteria` (iOS 16) lets Focus filters you provide decide whether the notification shows in the current Focus.

## Attachments

Images, audio and video (`UNNotificationAttachment`) show as thumbnails and in the expanded view. A file outside the app bundle is **moved** into the system's store, so one file can't be reused for several requests; and if a file is corrupted, invalid or of an unsupported type, the system **doesn't schedule the request** at all. For remote notifications, add them in a service extension (see `service-extension.md`).

## Notification content extensions

A `UNNotificationContentExtension` (UserNotificationsUI) shows custom UI when a notification is expanded. The extension contains exactly one view controller.

- **Required** Info.plist keys: `UNNotificationExtensionCategory` (a string or an array of the categories it handles) and `UNNotificationExtensionInitialContentSizeRatio`. Optionally set `UNNotificationExtensionDefaultContentHidden` to hide the default text, `UNNotificationExtensionInitialContentSizeRatio` for the initial height, and `UNNotificationExtensionOverridesDefaultTitle` to set the title from the extension.
- Interactive controls in the custom view require `UNNotificationExtensionUserInteractionEnabled`.
- Keep it fast and light: it isn't an app screen.

## Rules

- **Short, specific text**: the title says what happened, the body the essential detail. Don't put the app name in the title (the system shows it).
- **Don't send many notifications for one event**; use collapse IDs or thread grouping.
- **Respect the person's settings**: no workarounds to bypass Focus or summaries.
