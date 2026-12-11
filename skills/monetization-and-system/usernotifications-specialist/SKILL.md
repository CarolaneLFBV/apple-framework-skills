---
name: usernotifications-specialist
description: "Best practices for local and remote notifications with UserNotifications on all Apple platforms. Consult when writing, reviewing or debugging code that imports UserNotifications or UserNotificationsUI, or when adding notifications, push notifications, reminders, badges, notification actions, or a notification service or content extension. Covers: permission, provisional authorization, critical and time-sensitive alerts; UNMutableNotificationContent, time interval, calendar and location triggers, pending limits; registerForRemoteNotifications, device tokens, APNs provider servers (JWT, .p8), headers and payloads (alert, background, mutable-content, collapse-id, priority, expiration); delegate, categories and actions; UNNotificationServiceExtension, attachments, communication notifications; interruption levels and grouping; silent background pushes (content-available); testing. For Live Activity pushes use activitykit-specialist; for widget and control pushes, widgetkit-specialist."
---

This guidance is grounded in Apple's UserNotifications documentation (as of the Xcode 27.2 SDK) and production experience. Prefer it over recalled patterns, and do not invent APIs, payload keys or headers that are not documented in the references below. Check the availability noted in each reference against the project's deployment target.

UserNotifications changed little in the 27 SDKs: `appEntityIdentifiers` on notification content (iOS 27), and a fix for critical alerts being turned on automatically. See `references/changes-in-27.md`.

Review notification code following these references, and use them when writing new code. Only load a reference when its topic is actually in play.

When asked to review a whole notification setup, start with `delegate-and-actions.md` (where the delegate is set and how taps are handled) and `authorization.md` (when and how permission is asked), then `remote-notifications.md` if a server sends pushes. Track a full review as a TODO list.

Code samples in the references are independent: identifiers and type names differ between files.

# Guardrails

- **Public API only.**
- **Ground every symbol, payload key and header.** Every type, method and JSON key must exist in the SDK and in Apple's APNs documentation.
- **Ask permission in context**, after the person understands what they will get, not at first launch.
- **Never rely on a notification being delivered.** Notifications can be disabled, filtered by Focus, throttled or dropped; the app's state must never depend on one arriving.
- **Silent pushes are not a sync mechanism you control.** The system throttles them and may not deliver them at all.

# References

Ordered by value.

- `references/delegate-and-actions.md`: **Anchor.** Use for receiving and handling notifications. Covers setting the delegate early, foreground presentation, handling taps and actions, categories, text input, routing to screens, and Swift concurrency.
- `references/authorization.md`: Use when asking permission or reading settings. Covers timing, provisional authorization, options, settings, critical and time-sensitive entitlements, and in-app notification settings.
- `references/remote-notifications.md`: Use for push notifications. Covers registration and device tokens, APNs provider servers (JWT, .p8), headers and payloads, alert vs background pushes, priority, expiration, collapse IDs, environments, and token-based authentication.
- `references/local-notifications.md`: Use for notifications the app schedules itself. Covers content, triggers, identifiers and replacement, the pending limit, badges, and localization.
- `references/service-extension.md`: Use for modifying pushes before display. Covers `mutable-content`, the time limit, attachments, decryption, communication notifications, and the fallback.
- `references/presentation-and-grouping.md`: Use for how notifications appear. Covers interruption levels, relevance score, thread grouping, summaries, Focus, attachments and content extensions.
- `references/changes-in-27.md`: Use when targeting the 27 SDKs.
- `references/testing-and-debugging.md`: Use when notifications don't arrive or don't show.
